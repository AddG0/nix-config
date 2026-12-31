# How Hyprland runs games: window rules, scanout and colour management, and SDR game mode.
{
  config,
  pkgs,
  lib,
  ...
}: let
  hdrMonitors = lib.filter (m: m.enabled && m.hdr) config.display.monitors;
  sdrGameMode = import ./_sdr-game-mode.nix {
    inherit lib pkgs hdrMonitors;
    hyprland = config.wayland.windowManager.hyprland.package;
  };
in {
  wayland.windowManager.hyprland.settings.bind = lib.optional (hdrMonitors != []) (lib.custom.hyprland.bind "SUPER + ALT + b" (lib.custom.hyprland.exec (lib.getExe sdrGameMode.toggle)));

  systemd.user.services.sdr-game-mode = lib.mkIf (hdrMonitors != [] && config.wayland.windowManager.hyprland.enable) {
    Unit = {
      Description = "Switch an HDR monitor to SDR while a fullscreen SDR game is on it";
      After = ["graphical-session.target"];
      PartOf = [config.lib.hyprland.sessionUnit];
    };
    Service = {
      ExecStart = lib.getExe sdrGameMode.switch;
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [config.lib.hyprland.sessionUnit];
  };

  # Forza's XWayland fullscreen-on-map crashes Hyprland 0.54.3; mkBefore so `tag +game` precedes its consumers.
  wayland.windowManager.hyprland.settings.window_rule = lib.mkMerge [
    (lib.mkBefore ([
        {
          match.title = "^(Forza Horizon \\d+)$";
          suppress_event = "fullscreen";
        }
        # Forza Horizon 6
        {
          match.class = "^(steam_app_2483190)$";
          suppress_event = "fullscreen";
        }
        # Scrap Mechanic maps its X11 window as a dialog, so Hyprland auto-floats it tiny.
        {
          match.class = "^(steam_app_387990)$";
          float = false;
        }
        # Hyprland stops frame callbacks on inactive workspaces, freezing gamescope until a resize.
        {
          match.class = "^(gamescope)$";
          render_unfocused = true;
        }
      ]
      ++ map (class: {
        match = {inherit class;};
        tag = "+game";
      })
      config.gaming.windowClasses
      ++ [
        # direct_scanout = 2 only scans out windows of content type game; gamescope's buffer shows garbage that way.
        {
          match = {
            tag = "game";
            class = "negative:^(gamescope)$";
          };
          content = "game";
        }
        # FLAKE-UPDATE: drop once hy3 pins Hyprland >= 0.57.1 (hyprwm/Hyprland#16013, #16732); Wine maps fixed-size windows maximized, and the unset_maximized toggle flips ARK's splash tiled/floating.
        {
          match.tag = "game";
          suppress_event = "maximize";
        }
      ]))
    # SDR game mode leaves monitors in HDR for windows with this tag.
    (lib.mapAttrsToList (id: _: {
      match.class = "^(steam_app_${id})$";
      tag = "+keep-hdr";
    }) (lib.filterAttrs (_: app: app.keepHdr) (config.programs.steam.config.apps or {})))
  ];

  wayland.windowManager.hyprland.settings.config.render = {
    direct_scanout = 2;
    # Default 3 ignores CM for scanout, so SDR games on an HDR output go oversaturated.
    non_shader_cm = 2;
    # Otherwise mode 2 gives non-"none" fullscreen windows an identity CTM and skips shader CM, oversaturating SDR games.
    non_shader_cm_interop = 1;
    # Auto HDR drops the HDR metadata for SDR fullscreen windows but keeps PQ-encoding them, washing them out.
    cm_auto_hdr = 0;
    # Auto adds an FP16 work buffer on HDR outputs, a second full-screen pass per frame (docs/work/overwatch-hdr/research.md).
    use_fp16 = 0;
  };
}
