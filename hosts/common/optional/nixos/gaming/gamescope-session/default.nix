# Steam Big Picture in gamescope ("Gaming Mode"): standalone as a host's only session, else switched with desktops through a marker file (ADR 0010).
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.gaming.gamescopeSession;
  steamBin = "${config.programs.steam.package}/bin/steam";

  # The handshake between the halves: the display tool writes both, the session loop reads them, and only this file spells the paths.
  # The marker picks what runs once the current half exits; no marker, as after quitting Steam, ends at the greeter.
  marker = ''"''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/gaming-session-next"'';
  sessionFlag = ''"''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/gamescope-session-active"'';

  # session.nix and display.nix are plain functions taking this module's pieces, not modules trading them through read-only options.
  display = import ./display.nix {
    inherit pkgs steamBin marker sessionFlag;
  };

  session = import ./session.nix {
    inherit lib pkgs cfg steamBin marker sessionFlag;
    displayFlagsCommand = lib.getExe display.displayFlags;
    watchDisplayCommand = lib.getExe display.watchDisplay;
    desktopSessions = config.desktops.sessions;
  };

  inherit (config.desktops) primarySession;
  gamingSessionKey = "gaming-mode";
in {
  options.gaming.gamescopeSession = {
    standalone = lib.mkEnableOption "gamescope as the host's only session — autologin straight into it, no desktop to switch to";

    extraEnv = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = {};
      example = {VK_LOADER_DRIVERS_SELECT = "*nvidia*";};
      description = "Environment for the gamescope session, so per-host GPU picks stay out of the global env.";
    };

    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      example = ["--disable-layers"];
      description = "Extra gamescope flags for this host.";
    };

    # Read-only so the Decky plugin can reach it without duplicating steamBin.
    displayTool = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      default = display.setDisplay;
      description = "Helper that records which monitor and mode gamescope should start on, then restarts the session.";
    };
  };

  # Both shapes go through mkIf, never a bare `if` on cfg.standalone: reading config to pick the shape of config is infinite recursion.
  config = lib.mkMerge [
    {
      systemd.tmpfiles.rules = [
        "L+ /usr/bin/steamos-session-select - - - - ${lib.getExe session.sessionSelect}"
      ];
      # -steamos3 makes Steam call SteamOS's update and branch helpers; Jovian's stubs answer them inside its FHS env.
      programs.steam.extraPackages = [pkgs.jovianPackages.jovian-stubs];
    }

    (lib.mkIf cfg.standalone {
      desktops = {
        sessions.${gamingSessionKey} = {
          displayName = "Gaming Mode";
          command = lib.getExe session.standaloneSession;
          desktop = false;
        };
        # The default prefers any desktop, which would take autologin away from gamescope.
        primarySession = lib.mkDefault gamingSessionKey;
      };
      services.displayManager.autoLogin.enable = true;
    })
    (lib.mkIf (!cfg.standalone) {
      assertions = [
        {
          assertion = primarySession != null && primarySession != gamingSessionKey;
          message = "gaming.gamescopeSession: Switch to Desktop needs a desktop session, but desktops.primarySession is ${builtins.toJSON primarySession}. Import a desktop, or set standalone = true.";
        }
      ];

      desktops = {
        sessionWrapper = "${lib.getExe session.dispatcher} desktop";
        sessions.${gamingSessionKey} = {
          displayName = "Gaming Mode";
          command = "${lib.getExe session.dispatcher} gamescope ${lib.optionalString (config.desktops.defaultDesktopCommand != null) config.desktops.defaultDesktopCommand}";
          desktop = false;
        };
      };
      environment.systemPackages = [session.enterGamingApp];
    })
  ];
}
