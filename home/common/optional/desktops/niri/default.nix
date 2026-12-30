# Home half of niri (scrollable-tiling compositor): outputs from display.monitors, session wiring and settings.
{
  config,
  lib,
  pkgs,
  ...
}: let
  transformToNiri = {
    "normal" = {};
    "90" = {rotation = 90;};
    "180" = {rotation = 180;};
    "270" = {rotation = 270;};
    "flipped" = {flipped = true;};
    "flipped-90" = {
      rotation = 90;
      flipped = true;
    };
    "flipped-180" = {
      rotation = 180;
      flipped = true;
    };
    "flipped-270" = {
      rotation = 270;
      flipped = true;
    };
  };
in {
  imports = [
    ../common
    ../common/wayland-wm
    ../common/wayland-wm/personal
    ./binds.nix
    ./btop.nix
  ];

  desktops.defaultSession = lib.mkDefault "niri";

  systemd.user.targets.bare-compositor-session.Install.WantedBy = ["niri.service"];

  desktop.session.dpms.niri = let
    niri = lib.getExe config.programs.niri.package;
  in {
    off = "${niri} msg action power-off-monitors";
    on = "${niri} msg action power-on-monitors";
  };

  programs.niri.settings = {
    # Outputs
    outputs = builtins.listToAttrs (
      map (m: {
        name = m.output;
        value =
          if !m.enabled
          then {enable = false;}
          else {
            # niri matches refresh to the millihertz (144 misses 143.997), so take the highest rate; pin `mode.refresh` to go lower.
            mode = {
              inherit (m) width height;
              refresh = null;
            };
            inherit (m) scale;
            transform = transformToNiri.${m.transform};
            position = {
              inherit (m) x y;
            };
            variable-refresh-rate = m.vrr != "off";
          };
      })
      config.display.monitors
    );

    input.keyboard.xkb = {
      layout = "us";
      options = "caps:escape";
    };

    input.mouse = {
      accel-profile = "flat"; # no acceleration
    };

    # 0% never scrolls the view, so brushing a half-visible column doesn't slide the strip.
    input.focus-follows-mouse = {
      enable = true;
      max-scroll-amount = "0%";
    };

    input.touchpad = {
      tap = true;
      dwt = true;
      drag = false;
      natural-scroll = true;
    };

    # Ask apps to omit client-side title bars
    prefer-no-csd = true;

    hotkey-overlay.skip-at-startup = true;

    xwayland-satellite.path = lib.getExe pkgs.xwayland-satellite;

    # Environment
    environment = {
      "ELECTRON_OZONE_PLATFORM_HINT" = "wayland"; # Electron apps (Slack, Discord, VS Code) use native Wayland
    };

    # Layout
    layout = {
      gaps = 8;

      center-focused-column = "never";

      preset-column-widths = [
        {proportion = 1.0 / 3.0;}
        {proportion = 1.0 / 2.0;}
        {proportion = 2.0 / 3.0;}
      ];

      default-column-width = {proportion = 1.0 / 2.0;};

      focus-ring = {
        enable = true;
        width = 2;
        active.color = "#7fc8ff";
        inactive.color = "#505050";
      };

      border.enable = false;
    };

    # Rounded corners for Noctalia
    window-rules = [
      {
        geometry-corner-radius = let
          r = 12.0;
        in {
          top-left = r;
          top-right = r;
          bottom-left = r;
          bottom-right = r;
        };
        clip-to-geometry = true;
      }
    ];
  };
}
