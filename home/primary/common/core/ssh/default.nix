# My ssh credential policy: key order and agent forwarding to every host; home/common/core/ssh is the shared half.
{
  config,
  lib,
  ...
}: let
  # Public halves only, so they're safe to commit.
  primaryKeys = lib.custom.relativeToHosts "common/users/primary/keys";
  sshPublicKeyEntries = lib.attrsets.mapAttrs' (
    filename: _:
      lib.nameValuePair ".ssh/${filename}" {source = "${primaryKeys}/${filename}";}
  ) (builtins.readDir primaryKeys);

  hosts = [
    "ghost"
  ];
  hostDomains = map (h: "${h}.${config.hostSpec.domain}") hosts;
  hostAll = hosts ++ hostDomains;
  hostString = lib.concatStringsSep " " hostAll;

  hostsAddrConfig =
    lib.attrsets.mapAttrs' (host: value: {
      name = host;
      # Attribute name is the `Host` pattern (header defaults to "Host ${name}").
      value = lib.hm.dag.entryAfter ["ssh-hosts"] {
        HostName = value.ipv4;
        Port = config.hostSpec.networking.ports.tcp.ssh;
        ForwardAgent = true;
      };
    })
    config.hostSpec.networking.hostsAddr;
in {
  programs.ssh.settings =
    {
      # IdentityFile accumulates across matches, so a block naming its own key is tried ahead of this one.
      "*".IdentityFile = "~/.ssh/primary.pub";

      # Stable attr name for DAG ordering; the real pattern is in the header.
      "ssh-hosts" = lib.hm.dag.entryAfter ["*"] {
        header = "Host ${hostString}";
        ForwardAgent = true;
      };
      # Only mine: the shared mux socket keeps whichever account logs in first.
      "git" = {
        header = "Host gitlab.com github.com";
        User = "git";
        IdentityFile = "~/.ssh/primary.pub";
        IdentitiesOnly = true;
      };
      "gitlab" = {
        header = "Host gitlab.com";
        # gitlab.com:22 drops intermittently; altssh:443 is the same SSH.
        HostName = "altssh.gitlab.com";
        Port = 443;
      };
    }
    // hostsAddrConfig;

  home.file = sshPublicKeyEntries;
}
