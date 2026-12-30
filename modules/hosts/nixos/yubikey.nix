# Yubikey: pcscd, udev rules, FIDO U2F PAM. Per host run `yubikey-enroll`; without its u2f_keys file pam_u2f silently falls back to the password.
# Per key run `ykman config usb --disable OTP` (a brushed contact types a code into the focused window) and `ykman fido access change-pin` (1Password needs a PIN).
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.yubikey;

  # Session IDs shift (greetd respawn, suspend), so activate every seat0 session rather than `loginctl activate 1`.
  activateSeat0Sessions = pkgs.writeShellScript "yubikey-activate-seat0" ''
    set -eu
    ${pkgs.systemd}/bin/loginctl list-sessions --no-legend 2>/dev/null \
      | ${pkgs.gawk}/bin/awk '$4 == "seat0" { print $1 }' \
      | while read -r sid; do
          ${pkgs.systemd}/bin/loginctl activate "$sid" 2>/dev/null || true
        done
  '';

  # Touch proves intent, not identity: anyone holding the key can unlock; the LED is the only tap prompt.
  unlockHelper = pkgs.writeShellApplication {
    name = "yubikey-unlock-helper";
    runtimeInputs = with pkgs; [coreutils gawk systemd util-linux pamtester];
    text = ''
      # Brief settle so pcscd/FIDO interfaces are ready before PAM talks to them.
      sleep 0.3

      sess_line=$(loginctl list-sessions --no-legend 2>/dev/null \
        | awk '$4 == "seat0"' | head -1) || true
      if [ -z "''${sess_line:-}" ]; then exit 0; fi
      user=$(echo "$sess_line" | awk '{ print $3 }')
      if [ -z "''${user:-}" ]; then exit 0; fi

      # runuser drops to the target user so pam_u2f resolves their u2f_keys
      # under $HOME. stdin closed because there's no interactive prompt to feed.
      if runuser -u "$user" -- \
           pamtester yubikey-unlock "$user" authenticate \
           </dev/null
      then
        loginctl unlock-sessions
      fi
    '';
  };
in {
  options.yubikey = {
    enable = lib.mkEnableOption "yubikey support: pcscd, udev rules, and FIDO U2F PAM for login and sudo";

    autoScreenActivate = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Activate every seat0 session when a yubikey FIDO device is inserted.
        Does NOT bypass the lock screen — the user still authenticates
        normally. Useful when the screen has blanked from idle.
      '';
    };

    autoScreenUnlock = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Dismiss the lock screen when a yubikey is inserted AND the user
        physically taps it. Cryptographically bound: the udev rule fires a
        helper that runs pamtester against a dedicated `yubikey-unlock` PAM
        service containing only pam_u2f. The yubikey must hold a credential
        enrolled in `~/.config/Yubico/u2f_keys` (via the yubikey-enroll
        script), and the user must touch the key. On success the helper
        calls `loginctl unlock-sessions`, which hypridle's `unlock_cmd`
        turns into a SIGUSR1 to hyprlock.

        UX: insert key -> yubikey LED flashes asking for a tap (no on-screen
        prompt — the udev-launched helper has no TTY for the `cue` text)
        -> tap -> unlock. No password.

        Security model: identical to sudo's tap auth. Defeats spoofed-serial
        USB devices. Does NOT defeat a stolen physical key — anyone holding
        the key can tap it.
      '';
    };

    autoScreenLock = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Lock all sessions when a yubikey FIDO device is removed.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    services.pcscd.enable = true;

    services.udev.packages = [
      pkgs.yubikey-personalization
      pkgs.libfido2
    ];

    environment.systemPackages = with pkgs; [
      yubikey-manager
      libfido2
      pam_u2f
      pamtester
    ];

    security.pam = {
      u2f = {
        enable = true;
        settings.cue = true;
      };
      services = {
        login.u2fAuth = true;
        sudo.u2fAuth = true;

        # Off at the greeter: a password login unlocks the keyring, a tap doesn't.
        greetd.u2fAuth = lib.mkIf config.services.greetd.enable false;
        sddm.u2fAuth = lib.mkIf config.services.displayManager.sddm.enable false;

        # pam_u2f only, so the unlock helper's pamtester check skips the password/keyring stack.
        yubikey-unlock.text = lib.mkIf cfg.autoScreenUnlock ''
          auth required ${pkgs.pam_u2f}/lib/security/pam_u2f.so cue
          account required ${pkgs.linux-pam}/lib/security/pam_permit.so
        '';
      };
    };

    services.udev.extraRules =
      lib.optionalString cfg.autoScreenActivate ''
        SUBSYSTEM=="hid", ACTION=="add", ENV{HID_NAME}=="Yubico Yubi*", RUN+="${activateSeat0Sessions}"
      ''
      + lib.optionalString cfg.autoScreenUnlock ''
        SUBSYSTEM=="hid", ACTION=="add", ENV{HID_NAME}=="Yubico Yubi*", RUN+="${pkgs.systemd}/bin/systemd-run --no-block ${unlockHelper}/bin/yubikey-unlock-helper"
      ''
      + lib.optionalString cfg.autoScreenLock ''
        SUBSYSTEM=="hid", ACTION=="remove", ENV{HID_NAME}=="Yubico Yubi*", RUN+="${pkgs.systemd}/bin/loginctl lock-sessions"
      '';
  };
}
