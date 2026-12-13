# Holds monitors at their VR layout (vrRefreshRate, vrScale, and the moves those force) for each SteamVR session, and back to their declared modes after, under Hyprland or niri.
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
  onHyprland = config.wayland.windowManager.hyprland.enable && vrMonitors != [];

  # The monitor's declared monitorv2 block at its VR layout; hyprlang needs `output` first.
  hyprlandAtVrLayout = vr:
    pkgs.writeText "${vr.output}-at-vr-layout.conf" (lib.hm.generators.toHyprconf {
      attrs.monitorv2 = [(hyprLib.monitorv2 vr)];
      inherit (config.wayland.windowManager.hyprland) importantPrefixes;
    });

  target = config.programs.steamvr.session.target;

  # The layout unit applies at the start of each SteamVR session and restores at its end; the recover unit restores at login what a session cut short left applied.
  layoutUnits = {
    suffix,
    sessionUnit,
    backend,
    compositor,
    held,
    heldCondition,
    monitors,
  }: let
    run = action: "${lib.getExe (pkgs.callPackage ./layout.nix {inherit backend compositor held;})} ${action} ${lib.escapeShellArgs monitors}";
  in {
    "steamvr-monitor-layout-${suffix}" = {
      Unit = {
        Description = "Monitors at their VR layout while SteamVR runs: lower rates free a display head, larger scales stay legible in the headset";
        # Applied before the session counts as started, so vrcompositor finds the head free.
        Before = [target];
        PartOf = [target];
        # Only under the compositor this layout is for.
        Requisite = [sessionUnit];
        After = [sessionUnit];
      };
      Service = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = run "apply";
        ExecStop = run "restore";
      };
      Install.WantedBy = [target];
    };
    "steamvr-monitor-layout-recover-${suffix}" = {
      Unit =
        {
          Description = "Restore the declared monitor modes a cut-short SteamVR session left at its VR layout";
          After = ["graphical-session.target"];
          PartOf = [sessionUnit];
        }
        // heldCondition;
      Service = {
        Type = "oneshot";
        ExecStart = run "restore";
      };
      Install.WantedBy = [sessionUnit];
    };
  };
in {
  # Sourced last so it overrides the declared monitorv2 blocks key by key, and any reload keeps the VR rates.
  wayland.windowManager.hyprland.extraConfig = lib.mkIf onHyprland ''
    source = ${hyprlandFragment}
  '';

  # Hyprland's source directive errors on a missing file, so it must exist before onFilesChange reloads.
  home.activation.createSteamvrRefreshRatesFragment = lib.mkIf onHyprland (lib.hm.dag.entryBetween ["linkGeneration"] ["writeBoundary"] ''
    if [ ! -f ${lib.escapeShellArg hyprlandFragment} ]; then
      run mkdir -p ${lib.escapeShellArg (dirOf hyprlandFragment)}
      run touch ${lib.escapeShellArg hyprlandFragment}
    fi
  '');

  programs.steamvr.session.enable = lib.mkIf (vrMonitors != []) true;

  systemd.user.services = lib.mkIf (vrMonitors != []) (lib.mkMerge [
    (lib.mkIf onHyprland (layoutUnits {
      suffix = "hyprland";
      inherit (config.lib.hyprland) sessionUnit;
      backend = ./hyprland.sh;
      compositor = config.wayland.windowManager.hyprland.package;
      held = hyprlandFragment;
      heldCondition.ConditionFileNotEmpty = hyprlandFragment;
      monitors = map hyprlandAtVrLayout vrMonitors;
    }))
    # niri's options exist on every NixOS host, so ask the system whether it runs niri.
    (lib.mkIf (osConfig.programs.niri.enable or false) (layoutUnits {
      suffix = "niri";
      sessionUnit = "niri.service";
      backend = ./niri.sh;
      compositor = config.programs.niri.package;
      held = "$XDG_RUNTIME_DIR/steamvr-monitor-layout.held";
      heldCondition.ConditionPathExists = "%t/steamvr-monitor-layout.held";
      # OUTPUT SIZE VR_RATE VR_SCALE VR_X Y RATE SCALE X: the VR layout, then what restoring puts back.
      monitors = map ({
        declared,
        vr,
      }:
        lib.concatMapStringsSep " " toString [vr.output "${toString vr.width}x${toString vr.height}" vr.refreshRate vr.scale vr.x vr.y declared.refreshRate declared.scale declared.x])
      changed;
    }))
  ]);
}
