# Beat Saber's game version, mods and maps stay with BSManager: mods only load on the version they were built for.
{
  config,
  lib,
  pkgs,
  ...
}: let
  settings = "${config.xdg.configHome}/bs-manager/config.json";
  # BSManager's setup asks for both unless <data home>/BSManager exists and proton-folder holds proton plus wine.
  installFolder = "${config.xdg.dataHome}/BSManager";
  protonFolder = "${config.home.homeDirectory}/${config.xdg.dataFile."Steam/compatibilitytools.d/GE-Proton".target}";

  # Steam's launch options for Beat Saber (gamemoderun, game-output, its env) as one wrapper taking the game command.
  steamLaunch = lib.getExe config.programs.steam.config.apps."620980".wrapper.package;
  # BSManager runs Proton itself; a scope named like Steam's per-game one keeps the game's wine processes, which re-parent to systemd, in one cgroup that game isolation takes whole.
  launchWrapper = "${pkgs.systemd}/bin/systemd-run --user --scope --collect --unit=app-steam-app620980-bsmanager-$$ ${steamLaunch}";
in {
  imports = [./saves.nix];

  home.packages = [pkgs.bs-manager];

  home.activation.beatSaberModManagerSetup = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run mkdir -p ${lib.escapeShellArg installFolder} "$(dirname ${lib.escapeShellArg settings})"
    # Its first-run setup needs proton-folder before BSManager ever writes the file.
    [ -s ${lib.escapeShellArg settings} ] || run install -m 644 ${pkgs.writeText "bs-manager-config.json" "{}"} ${lib.escapeShellArg settings}
    ${lib.custom.mkJsonSettingsMerge {
      inherit pkgs;
      name = "bs-manager-settings";
      file = settings;
      settings = {
        "proton-folder" = protonFolder;
        # Read by overlays/common/gaming/bs-manager/run-the-game-through-a-launch-wrapper.nix.
        "launch-wrapper" = launchWrapper;
      };
      inherit (config.xdg) stateHome;
    }}
  '';
}
