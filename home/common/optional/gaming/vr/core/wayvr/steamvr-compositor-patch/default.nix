# Patches SteamVR 2.19.6's vrcompositor so an overlay freeing a texture no longer crashes it, at login and whenever Steam rewrites the file.
{
  config,
  lib,
  pkgs,
  ...
}: let
  # A path unit needs a literal path, so this is Steam's default library, as in hosts/common/optional/nixos/vr/core.nix.
  vrcompositor = "${config.home.homeDirectory}/.local/share/Steam/steamapps/common/SteamVR/bin/linux64/vrcompositor";

  # DestroyTexture's jne skips the `*ppTexture = nullptr` store; retarget it there: https://github.com/ValveSoftware/SteamVR-for-Linux/issues/1078
  build = {
    unpatched_sha256 = "0e74551cce4eb6fc542972814d0bbb3e0ff226d9bbb6f06f0fc74ed7fe8249d4";
    patched_sha256 = "3ad1e0ec331eaa474831d96adf5d46638cb466de72bef41dadb42dab1664d924";
    offset = "0x4428be";
    patched_byte = "76";
  };

  patcher = pkgs.writeShellApplication {
    name = "steamvr-compositor-patch";
    runtimeInputs = [pkgs.coreutils];
    text = ''
      ${lib.toShellVars build}
      ${builtins.readFile ./patch.sh}
    '';
  };

  checkBuild = pkgs.writeShellApplication {
    name = "steamvr-compositor-check-build";
    runtimeInputs = [pkgs.coreutils];
    text = ''
      ${lib.toShellVars {inherit (build) unpatched_sha256 patched_sha256;}}
      ${builtins.readFile ./check-build.sh}
    '';
  };
in {
  # A rebuild is where this gets seen, so it says when SteamVR has moved past the patched build.
  home.activation.steamvrCompositorPatchBuild = lib.hm.dag.entryAfter ["writeBoundary"] ''
    notice=$(${lib.getExe checkBuild} ${lib.escapeShellArg vrcompositor}) || notice="steamvr-compositor-patch: could not hash ${vrcompositor}"
    if [ -n "$notice" ]; then warnEcho "$notice"; fi
  '';

  systemd.user = {
    paths.steamvr-compositor-patch = {
      Unit.Description = "Watch SteamVR's vrcompositor for Steam rewriting it";
      Path.PathChanged = vrcompositor;
      Install.WantedBy = ["paths.target"];
    };

    # The patcher's own rename re-triggers this once, which then finds the file patched and writes nothing.
    services.steamvr-compositor-patch = {
      Unit.Description = "Patch SteamVR 2.19.6's vrcompositor overlay-texture crash";
      Service = {
        Type = "oneshot";
        ExecStart = "${lib.getExe patcher} ${lib.escapeShellArg vrcompositor}";
      };
      Install.WantedBy = ["default.target"];
    };
  };
}
