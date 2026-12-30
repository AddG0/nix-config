# RLBot v5, a bot framework for Rocket League. It starts the game through the Proton shim below, which also injects the BakkesMod mod; normal Steam launches are untouched.
{customPkgs, ...}: {
  config,
  lib,
  ...
}: let
  cfg = config.programs.rlbot;

  appId = "252950"; # Rocket League
  # null without the steam-config module; every use below guards for it.
  compatToolName = config.programs.steam.config.apps.${appId}.compatTool or null;
  compatToolLink = "Steam/compatibilitytools.d/${compatToolName}";

  # `or false`: hosts without the bakkesmod module have no such option at all.
  bakkesmod = config.programs.bakkesmod.enable or false;
in {
  options.programs.rlbot = {
    enable = lib.mkEnableOption "RLBot v5, the Rocket League bot framework";
    package = lib.mkPackageOption customPkgs "rlbot" {pkgsText = "pkgs.addg";};
    serverPackage = lib.mkPackageOption customPkgs "rlbot-server" {pkgsText = "pkgs.addg";};
  };

  config = lib.mkIf cfg.enable {
    home.packages = [cfg.package];

    # Core exits when its last client leaves; Restart revives it mid-session, and only the rlbot command starts it.
    systemd.user.services.rlbot-server = {
      Unit = {
        Description = "RLBotServer (RLBot v5 match server)";
        PartOf = ["graphical-session.target"];
        # Every match end is a clean exit, so the default start limit would strand the unit in `failed`.
        StartLimitIntervalSec = 0;
      };
      Service = {
        ExecStart = lib.getExe cfg.serverPackage;
        Restart = "always";
        RestartSec = 1;
      };
    };

    warnings = lib.optional (compatToolName == null) ''
      programs.rlbot: no steam-config entry for app ${appId}, so no compatibility
      tool could be republished for RLBot. Core will fall back to stock Proton,
      which cannot run on NixOS.
    '';

    assertions = [
      {
        assertion = compatToolName == null || config.xdg.dataFile ? ${compatToolLink};
        message = "programs.rlbot: no compatibilitytools.d entry for '${toString compatToolName}' to republish.";
      }
    ];

    # Core only scans steamapps/common, not compatibilitytools.d; see pkgs/by-name/rlbot-proton-shim.
    xdg.dataFile = lib.mkIf (compatToolName != null) {
      "Steam/steamapps/common/Proton-RLBot".source = customPkgs.rlbot-proton-shim.override ({
          inherit compatToolName;
          proton = config.xdg.dataFile.${compatToolLink}.source;
        }
        // lib.optionalAttrs bakkesmod {
          injector = config.programs.bakkesmod.injectorPackage;
        });
    };
  };
}
