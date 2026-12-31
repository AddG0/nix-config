{
  pkgs,
  lib,
  config,
  ...
}: let
  package = pkgs.hyprland;

  hypr = lib.custom.hyprland;
  hyprLib = import ./lib.nix {inherit lib;};
  primaryMonitor = lib.findFirst (m: m.primary) null config.display.monitors;
in {
  wayland.windowManager.hyprland = {
    inherit package;
    enable = true;
    configType = "lua";
    # Portals come from the system; HM's would point NIX_XDG_DESKTOP_PORTAL_DIR at a dir holding only xdph.
    portalPackage = null;
    settings = {
      env = hypr.env {
        NIXOS_OZONE_WL = "1";
        MOZ_ENABLE_WAYLAND = "1";
        MOZ_WEBRENDER = "1";
        _JAVA_AWT_WM_NONREPARENTING = "1";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        QT_QPA_PLATFORM = "wayland";

        GDK_BACKEND = "wayland";
        OGL_DEDICATED_HW_STATE_PER_CONTEXT = "ENABLE_ROBUST";

        # Hyprland's setcap (cap_sys_nice) wrapper makes glibc strip TZDIR
        # (unsecvars.h), so children can't resolve a bare TZ name and fall to
        # UTC. See nixpkgs#526193.
        TZDIR = "/etc/zoneinfo";
      };

      monitor =
        map hyprLib.monitorRule config.display.monitors
        ++ lib.optional config.display.defaultMonitor.enable {
          output = "";
          mode = "preferred";
          position = "auto";
          scale = 1;
        };

      config = {
        # Layout
        general = {
          gaps_in = 5;
          gaps_out = 10;
        };

        # Misc
        misc = {
          disable_hyprland_logo = true;
          disable_splash_rendering = true;
        };

        # This always shows up after updates, and on impermanent systems
        ecosystem = {
          no_update_news = true;
          no_donation_nag = true;
        };

        debug.disable_logs = false;

        # Input
        input = {
          kb_layout = "us";
          kb_options = "caps:escape";
          follow_mouse = 1;
          mouse_refocus = false;
          natural_scroll = false;
          touchpad = {
            natural_scroll = true;
            disable_while_typing = true;
          };
          force_no_accel = false;
          numlock_by_default = true;
          # "current" binds the pad to the focused monitor; empty spans (and distorts) across all.
          tablet.output = "current";
        };
      };

      # Window Rules
      window_rule = [
        {
          match.class = "^(foot-float)$";
          float = true;
        }
        {
          match.class = "^(yad|nm-connection-editor|pavucontrol)$";
          float = true;
        }
        {
          match.class = "^(xfce-polkit|kvantummanager|qt5ct)$";
          float = true;
        }
        {
          match.class = "^(feh|imv|Gpicview|Gimp|nomacs)$";
          float = true;
        }
        {
          match.class = "^(VirtualBox Manager|qemu|Qemu-system-x86_64)$";
          float = true;
        }
        {
          match.class = "^(xfce4-appfinder)$";
          float = true;
        }
        # IntelliJ / JetBrains (splash leaks the coroutine class)
        {
          match = {
            class = "^(jetbrains-idea)$";
            title = "^(IntelliJ IDEA User Agreement)$";
          };
          float = true;
        }
        {
          match.class = "^(kotlinx-coroutines-scheduling-CoroutineScheduler\\$Worker)$";
          float = true;
        }
        {
          match.title = "^(Gateway to .*)$";
          tag = "+hidden";
        }
        {
          match.title = "^(foot-full)$";
          float = true;
          move = [0 0];
          size = ["monitor_w" "monitor_h"];
        }
        {
          match.title = "^(Select what to share)$";
          float = true;
        }
        {
          match.class = "^(AWS VPN Client)$";
          tag = "+hidden";
        }
        {
          match.class = "^(me\\.kavishdevar\\.librepods|librepods|applinux)$";
          tag = "+hidden";
        }
        # Slack huddle — its title changes once connected, so match the initial one
        {
          match = {
            class = "^(slack)$";
            initial_title = "^(Slack - Huddle Preview)$";
          };
          float = true;
          size = [506 392];
        }
        # Spotify — size/center resolve once, against whichever monitor it maps on
        {
          match.class = "^(Spotify|spotify)$";
          tag = "+hidden";
          size = ["monitor_w*0.45" "monitor_h*0.64"];
          center = true;
        }
      ];

      # Set the X11 primary monitor so the Steam overlay picks the right
      # output/scale.
      on =
        lib.optional (primaryMonitor != null)
        (hypr.onStart "${lib.getExe pkgs.xrandr} --output ${primaryMonitor.output} --primary");
    };
    systemd = {
      enable = false; # UWSM handles session management
    };
  };

  # Browsers send no cursor_mode, and xdph's default is hidden; 2 embeds the cursor in screenshares.
  xdg.configFile."hypr/xdph.conf".text = ''
    screencopy:cursor_mode = 2
  '';

  # systemd user-manager environment for cursor.
  #
  # Stylix sets XCURSOR_THEME/XCURSOR_SIZE via home.sessionVariables, but
  # that only reaches shell sessions — systemd user services (e.g.
  # app-steam@autostart) start before UWSM finalizes those vars into the
  # user manager, so they inherit a stripped env and apps render with the
  # XWayland default (48px) cursor. systemd reads ~/.config/environment.d/*.conf
  # at user-manager startup, before any user service runs, so seeding the
  # cursor vars here is the earliest point in the boot ordering they can
  # land. Hyprland itself is a systemd user unit under UWSM, so it picks
  # these up too — no need to also set them in wayland.windowManager.env.
  #
  # HYPRCURSOR_* intentionally not set: Bibata is xcursor-only, and pointing
  # HYPRCURSOR_THEME at a non-hyprcursor theme caused inconsistent sizing
  # on native Wayland apps.
  xdg.configFile."environment.d/10-cursor.conf" = lib.mkIf (config.stylix.cursor != null) {
    text = ''
      XCURSOR_THEME=${config.stylix.cursor.name}
      XCURSOR_SIZE=${toString config.stylix.cursor.size}
    '';
  };

  # Autostarted apps miss Hyprland's env; as X11 clients they can't tell they're hidden and keep rendering.
  xdg.configFile."environment.d/20-ozone-wayland.conf".text = ''
    NIXOS_OZONE_WL=1
  '';
}
