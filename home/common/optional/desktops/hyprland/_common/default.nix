# Hyprland's home half shared by every Hyprland variant: imports its parts and wires the greetd session.
{
  config,
  lib,
  pkgs,
  ...
}: {
  imports = [
    ../../common
    ../../common/wayland-wm
    ./settings.nix
    ./binds.nix
    ./screenshots
    ./plugins
    ./hyprmoncfg.nix
    ./pip.nix
    ./popups-under-fullscreen
    ./hidden-windows.nix
    ./output-targets
    ./btop.nix
    ./hyprtoolkit.nix
    ./monitor-control.nix
    ./recovery.nix
  ];

  desktops.defaultSession = lib.mkDefault "hyprland";

  # wayland session entry for greetd
  home.file.".wayland-session" = {
    source = "${pkgs.hyprland}/bin/Hyprland";
    executable = true;
  };

  desktop.session.dpms.Hyprland = let
    hyprctl = lib.getExe' config.wayland.windowManager.hyprland.package "hyprctl";
  in {
    off = "${hyprctl} dispatch 'hl.dsp.dpms({ action = \"off\" })'";
    on = "${hyprctl} dispatch 'hl.dsp.dpms({ action = \"on\" })'";
  };

  lib.hyprland = let
    # UWSM (runs the compositor as a systemd unit) names it after the desktop ID; the hyprland-uwsm session starts hyprland.desktop.
    sessionUnit = "wayland-wm@hyprland.desktop.service";
  in {
    inherit sessionUnit;
    # Re-binds a unit to Hyprland alone, e.g. hyprpolkitagent: HM puts it on the kit target, and niri brings its own agent.
    startWithHyprland = {
      Install.WantedBy = lib.mkForce [sessionUnit];
      Unit.PartOf = lib.mkForce [sessionUnit];
    };
  };

  systemd.user.targets.bare-compositor-session.Install.WantedBy = [config.lib.hyprland.sessionUnit];
  systemd.user.services.hyprpolkitagent = config.lib.hyprland.startWithHyprland;

  services.hyprpolkitagent.enable = true; # password prompts for apps asking for root

  # Provides gnome-keyring's SystemPrompter D-Bus service; without it apps like 1Password can't store credentials.
  home.packages = [pkgs.gcr_3];
}
