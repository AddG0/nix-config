{
  pkgs,
  config,
  lib,
  ...
}: let
  isLaptop = config.hostSpec.hostType == "laptop";

  # Its monitor brightness sliders shell out to ddcutil.
  noctaliaPkg = pkgs.symlinkJoin {
    name = "noctalia-${pkgs.noctalia.version}";
    paths = [pkgs.noctalia];
    inherit (pkgs.noctalia) meta;
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/noctalia --prefix PATH : ${lib.makeBinPath [pkgs.ddcutil]}
    '';
  };
in {
  imports = [./_hyprland.nix ./_niri.nix];

  programs.noctalia = {
    enable = true;
    package = noctaliaPkg;

    # Run as a supervised systemd user service so noctalia auto-recovers when it
    # dies instead of staying down until relaunched by hand.
    systemd.enable = true;

    # Functional/structural settings. Pure visual choices (bar
    # rounding/margins/opacity, shadow direction, color scheme) live in
    # ./visuals.nix to keep all personal-flavor theming centralized.
    settings = {
      shell = {
        # 12-hour clock.
        time_format = "{:%I:%M %p}";
        date_format = "%A, %x";
        avatar_path = "/var/lib/AccountsService/icons/${config.home.username}";
        setup_wizard_enabled = false;
      };

      # Widgets are named instance tokens; per-instance settings live in
      # [widget.*]. cpu/ram/input_volume are built-in seeded instances.
      bar.main = {
        position = "top";
        start = ["search" "clock" "cpu" "ram" "active_window" "media"];
        center = ["workspaces"];
        end =
          ["tray" "calendar" "bluetooth" "input_volume" "notifications" "volume"]
          ++ lib.optionals isLaptop ["power_profile" "battery"]
          ++ ["control-center"];
      };

      widget = {
        # Search button opens walker instead of noctalia's built-in launcher.
        search = {
          type = "custom_button";
          glyph = "search";
          tooltip = "Search";
          actions.left = "exec ${lib.getExe pkgs.walker}";
        };

        # Label by name, so niri's named workspaces read "1"/"2"/…; 3 chars fit Hyprland's "F1"-"F12".
        workspaces = {
          label_source = "name";
          max_label_chars = 3;
          # niri's trailing empty workspace is unnamed, so its positional label mimics a real one.
          hide_when_empty = true;
        };

        tray.drawer = true;

        # Seeded instance; restate type/device since this table replaces the seed.
        input_volume = {
          type = "volume";
          device = "input";
          show_label = false;
        };

        # strftime clock formats.
        clock = {
          format = "{:%I:%M %p %a, %b %d}";
          vertical_format = "{:%I\n%M %p}";
          tooltip_format = "{:%I:%M %p %a, %b %d}";
        };
      };

      audio = {
        enable_sounds = true; # master toggle: also un-mutes the notification cue
        sound_volume = 0.5;
        volume_change_sound = "${pkgs.kdePackages.ocean-sound-theme}/share/sounds/ocean/stereo/button-pressed.oga";
      };

      dock.enabled = false;

      # Show notifications on the primary monitor only on desktops; empty list
      # (all monitors) on laptops.
      notification.monitors = lib.optionals (!isLaptop) (
        map (m: m.output) (builtins.filter (m: m.primary or false) config.display.monitors)
      );

      weather = {
        enabled = true;
        unit = "imperial"; # metric = °C, imperial = °F
      };

      # sunrise/sunset are not a geolocation fallback — they apply only under
      # custom_schedule, which then overrides coordinates entirely.
      location.auto_locate = true;

      # wlsunset owns the night light (wayland-wm/night-light.nix); both can't hold gamma control.
      nightlight.enabled = false;

      # Native CalDAV/Google calendar (no evolution-data-server). Accounts are
      # added in-app via Control Center -> Calendar (OAuth tokens are runtime
      # secrets); the panel opens from the existing `clock` bar widget.
      calendar = {
        enabled = true;
        refresh_minutes = 15;
        event_time_format = "%I:%M %p"; # 12h, matching the clock/time formats above (upstream default is 24h)
      };

      wallpaper.enabled = false;

      brightness.enable_ddcutil = true;

      # hyprlock owns session locking; noctalia's pre-suspend lock races it for
      # the ext-session-lock and can strand the session locked with no client.
      lockscreen.lock_before_suspend = false;
    };
  };

  # Override the module's Restart=on-failure: always also recovers from a clean
  # exit, e.g. a session-teardown that drops only noctalia.
  systemd.user.services.noctalia.Service = {
    Restart = lib.mkForce "always";
    RestartSec = 1;
    # Bust the resolved-location cache before launch so weather
    # re-geolocates. As ExecStartPre it runs only after systemd has fully stopped
    # the old instance, so the exiting process can't rewrite what we just cleared.
    ExecStartPre = pkgs.writeShellScript "noctalia-bust-location" ''
      ${pkgs.coreutils}/bin/rm -f "''${XDG_CACHE_HOME:-$HOME/.cache}/noctalia/location.json"
      ${pkgs.coreutils}/bin/rm -rf /tmp/noctalia-location
    '';
  };

  # Restart noctalia when the timezone changes so its clock/weather
  # follow the new zone (a running process doesn't see TZ env-var changes).
  # automatic-timezoned (root) touches $XDG_RUNTIME_DIR/tz-changed on change;
  # this path unit reacts.
  systemd.user.paths.noctalia-tz-watch = {
    Unit = {
      Description = "Watch TZ-change marker to restart noctalia";
      PartOf = [config.wayland.systemd.target];
    };
    Path = {
      PathChanged = "%t/tz-changed";
      Unit = "noctalia-tz-restart.service";
    };
    # default.target is also reached at boot on lingering hosts, where there is
    # no noctalia to restart.
    Install.WantedBy = [config.wayland.systemd.target];
  };

  systemd.user.services.noctalia-tz-restart = {
    Unit = {
      Description = "Respawn noctalia after timezone change";
      After = ["graphical-session.target"];
      PartOf = [config.wayland.systemd.target];
    };
    Service = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "noctalia-tz-restart" ''
        # Publish the new zone to the user manager so the next start inherits it
        # (the unit's Environment= is empty; services inherit the manager env).
        TZ=$(${pkgs.coreutils}/bin/readlink -f /etc/localtime \
          | ${pkgs.gnugrep}/bin/grep -oP '(?<=zoneinfo/).*' || echo "UTC")
        ${pkgs.systemd}/bin/systemctl --user set-environment TZ="$TZ"

        # try-restart only restarts if already running; the initial launch is
        # owned by bare-compositor-session.target, and at boot this marker often fires
        # before the session is up, so try-restart no-ops instead of racing it.
        ${pkgs.systemd}/bin/systemctl --user try-restart noctalia.service || true
      '';
    };
  };
}
