# Hardened sshd: publickey only, root login only for colmena deploys.
{
  pkgs,
  lib,
  config,
  ...
}: let
  sshPort = config.hostSpec.networking.ports.tcp.ssh;
in {
  services.openssh = {
    enable = true;
    ports = [sshPort];

    settings = {
      # Publickey only: keyboard-interactive would still leave PAM to probe; https://infosec.mozilla.org/guidelines/openssh
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      AuthenticationMethods = "publickey";

      # One step above mkDefault: beats google-compute-config's "prohibit-password" while any plain host assignment still wins.
      PermitRootLogin = lib.mkOverride 999 (
        if config.hostSpec.colmena.enable
        then "prohibit-password"
        else "no"
      );

      # Logs which key's fingerprint authenticated, for audits.
      LogLevel = "VERBOSE";

      # Flood resistance; MaxSessions 15 because CIS's 4 breaks VS Code Remote-SSH, which opens 6-12 channels.
      MaxAuthTries = 3;
      LoginGraceTime = 30;
      MaxSessions = 15;
      PerSourcePenalties = "yes"; # sshd's own rate limiting of misbehaving IPs, instead of fail2ban

      # Drops a dead connection after ~10 min.
      ClientAliveInterval = 300;
      ClientAliveCountMax = 2;

      # Automatically remove stale sockets
      StreamLocalBindUnlink = "yes";
      # Disable remote port forwarding to external interfaces (security hardening)
      GatewayPorts = "no";
    };

    # ed25519 only: legacy relays that verify only ssh-rsa host keys (Google's SSH-in-browser, IAP) can't connect; add an rsa entry to allow them.
    hostKeys = [
      {
        path = "/etc/ssh/ssh_host_ed25519_key";
        type = "ed25519";
      }
    ];
  };

  # sudo by SSH agent key: pam_rssh, since pam_ssh_agent_auth doesn't support yubikeys; https://github.com/z4yx/pam_rssh
  security.pam.services.sudo = {config, ...}: {
    rules.auth.rssh = {
      order = config.rules.auth.ssh_agent_auth.order - 1;
      control = "sufficient";
      modulePath = "${pkgs.pam_rssh}/lib/libpam_rssh.so";
      settings.authorized_keys_command = pkgs.writeShellScript "get-authorized-keys" ''
        cat "/etc/ssh/authorized_keys.d/$1"
      '';
    };
  };

  networking.firewall.allowedTCPPorts = [sshPort];
}
