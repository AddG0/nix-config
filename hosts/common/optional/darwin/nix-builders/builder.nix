# Darwin counterpart to nixos/nix-builders/builder.nix.
{
  config,
  pkgs,
  ...
}: let
  inherit (import ../../_nix-builders.nix) builders publicKey;
  host = config.hostSpec.hostName;

  # Free on all darwin hosts; nix-darwin has no uid allocator, so it's pinned here.
  builderId = 531;
in {
  assertions = [
    {
      assertion = builders ? ${host};
      message = "nix-builders: ${host} imports nix-builders.builder but has no entry in hosts/common/optional/_nix-builders.nix, so no client will use it";
    }
  ];

  # nix-darwin only creates/deletes accounts it has been told it owns.
  users.knownUsers = ["builder"];
  users.knownGroups = ["builder"];

  users.groups.builder.gid = builderId;

  users.users.builder = {
    uid = builderId;
    gid = builderId;
    description = "Nix remote builder";
    home = "/var/lib/builder";
    createHome = true;

    # /etc/zshenv runs for non-interactive `zsh -c` too, which puts `nix-daemon` on the nix daemon's PATH; bash lacks SSH_SOURCE_BASHRC.
    shell = pkgs.zsh;

    openssh.authorizedKeys.keys = [publicKey];
  };

  nix.settings.trusted-users = ["builder"];

  # sshd's pam_sacl checks com.apple.access_ssh, which only nests admin, so builder is rejected before its key is read.
  system.activationScripts.postActivation.text = ''
    if ! dseditgroup -o checkmember -m builder com.apple.access_ssh | grep -q '^yes'; then
      echo "adding builder to the com.apple.access_ssh ACL" >&2
      dseditgroup -o edit -a builder -t user com.apple.access_ssh
    fi
  '';
}
