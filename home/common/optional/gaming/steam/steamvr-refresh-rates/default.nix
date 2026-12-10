# Drops each monitor with a vrRefreshRate to that rate while SteamVR runs, and back to its declared mode after, under Hyprland or niri.
{
  config,
  lib,
  osConfig ? null,
  pkgs,
  ...
}: let
  hyprLib = import ../../../desktops/hyprland/_common/lib.nix {inherit lib;};
  vrMonitors = lib.filter (m: m.enabled && m.vrRefreshRate != null) config.display.monitors;
  hyprlandFragment = import ./hyprland-fragment.nix config;
  watchHyprland = config.wayland.windowManager.hyprland.enable && vrMonitors != [];

  # The monitor's declared monitorv2 block with only the refresh rate changed; hyprlang needs `output` first.
  hyprlandAtVrRate = m:
    pkgs.writeText "${m.output}-at-vr-rate.conf" (lib.hm.generators.toHyprconf {
      attrs.monitorv2 = [(hyprLib.monitorv2 (m // {refreshRate = m.vrRefreshRate;}))];
      inherit (config.wayland.windowManager.hyprland) importantPrefixes;
    });

  watcherService = {
    sessionUnit,
    backend,
    compositor,
    held,
    monitors,
  }: {
    Unit = {
      Description = "Lower monitor refresh rates while SteamVR runs, freeing a display head for the headset";
      # The compositor's socket reaches the user manager only once the session is up.
      After = ["graphical-session.target"];
      PartOf = [sessionUnit];
    };
    Service = {
      ExecStart = "${lib.getExe (pkgs.callPackage ./watcher.nix {inherit backend compositor held;})} ${lib.escapeShellArgs monitors}";
      Restart = "on-failure";
      RestartSec = 30;
    };
    Install.WantedBy = [sessionUnit];
  };
in {
  # Sourced last so it overrides the declared monitorv2 blocks key by key, and any reload keeps the VR rates.
  wayland.windowManager.hyprland.extraConfig = lib.mkIf watchHyprland ''
    source = ${hyprlandFragment}
  '';

  # Hyprland's source directive errors on a missing file, so it must exist before onFilesChange reloads.
  home.activation.createSteamvrRefreshRatesFragment = lib.mkIf watchHyprland (lib.hm.dag.entryBetween ["linkGeneration"] ["writeBoundary"] ''
    if [ ! -f ${lib.escapeShellArg hyprlandFragment} ]; then
      run mkdir -p ${lib.escapeShellArg (dirOf hyprlandFragment)}
      run touch ${lib.escapeShellArg hyprlandFragment}
    fi
  '');

  systemd.user.services = lib.mkIf (vrMonitors != []) {
    steamvr-refresh-rates-hyprland = lib.mkIf watchHyprland (watcherService {
      inherit (config.lib.hyprland) sessionUnit;
      backend = ./hyprland.sh;
      compositor = config.wayland.windowManager.hyprland.package;
      held = hyprlandFragment;
      monitors = map hyprlandAtVrRate vrMonitors;
    });
    # niri's options exist on every NixOS host, so ask the system whether it runs niri.
    steamvr-refresh-rates-niri = lib.mkIf (osConfig.programs.niri.enable or false) (watcherService {
      sessionUnit = "niri.service";
      backend = ./niri.sh;
      compositor = config.programs.niri.package;
      held = "$XDG_RUNTIME_DIR/steamvr-refresh-rates.held";
      monitors = map (m: "${m.output} ${toString m.width}x${toString m.height} ${toString m.vrRefreshRate}") vrMonitors;
    });
  };
}
