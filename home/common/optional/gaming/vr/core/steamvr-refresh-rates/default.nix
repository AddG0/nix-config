# Holds monitors at their VR layout (vrRefreshRate, vrScale, and the moves those force) while SteamVR runs, and back to their declared modes after, under Hyprland or niri.
{
  config,
  lib,
  osConfig ? null,
  pkgs,
  ...
}: let
  hyprLib = import ../../../../desktops/hyprland/_common/lib.nix {inherit lib;};
  monitorLayout = import ../../_monitor-layout.nix {inherit lib;};
  declared = config.display.monitors;
  # Each enabled monitor the VR layout changes, as {declared, vr}.
  changed = lib.filter ({
    declared,
    vr,
  }:
    declared.enabled && (vr.refreshRate != declared.refreshRate || vr.scale != declared.scale || vr.x != declared.x))
  (lib.zipListsWith (declared: vr: {inherit declared vr;}) declared (monitorLayout.layout declared));
  vrMonitors = map (c: c.vr) changed;
  hyprlandFragment = monitorLayout.hyprlandFragment config;
  watchHyprland = config.wayland.windowManager.hyprland.enable && vrMonitors != [];

  # The monitor's declared monitorv2 block at its VR layout; hyprlang needs `output` first.
  hyprlandAtVrLayout = vr:
    pkgs.writeText "${vr.output}-at-vr-layout.conf" (lib.hm.generators.toHyprconf {
      attrs.monitorv2 = [(hyprLib.monitorv2 vr)];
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
      Description = "Hold monitors at their VR layout while SteamVR runs: lower rates free a display head, larger scales stay legible in the headset";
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
      monitors = map hyprlandAtVrLayout vrMonitors;
    });
    # niri's options exist on every NixOS host, so ask the system whether it runs niri.
    steamvr-refresh-rates-niri = lib.mkIf (osConfig.programs.niri.enable or false) (watcherService {
      sessionUnit = "niri.service";
      backend = ./niri.sh;
      compositor = config.programs.niri.package;
      held = "$XDG_RUNTIME_DIR/steamvr-refresh-rates.held";
      # OUTPUT SIZE VR_RATE VR_SCALE VR_X Y RATE SCALE X: the VR layout, then what restoring puts back.
      monitors = map ({
        declared,
        vr,
      }:
        lib.concatMapStringsSep " " toString [vr.output "${toString vr.width}x${toString vr.height}" vr.refreshRate vr.scale vr.x vr.y declared.refreshRate declared.scale declared.x])
      changed;
    });
  };
}
