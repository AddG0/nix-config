# Option `services.hassAgent`: go-hass-agent, Home Assistant's agent for desktops, as a user service with buttons Home Assistant can press.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.services.hassAgent;

  args = "--log-level=${cfg.logLevel}";

  commandsFile = (pkgs.formats.toml {}).generate "go-hass-agent-commands.toml" {
    button = map (b: lib.filterAttrs (_: v: v != null) b) cfg.buttons;
  };

  mqttPreferences = pkgs.callPackage ./mqtt-preferences.nix {};
in {
  options.services.hassAgent = {
    enable = lib.mkEnableOption "Home Assistant agent (go-hass-agent) running as a user service";

    package = lib.mkPackageOption pkgs "go-hass-agent" {};

    logLevel = lib.mkOption {
      type = lib.types.enum ["trace" "debug" "info" "warn" "error"];
      default = "info";
      description = "Agent log level.";
    };

    buttons = lib.mkOption {
      default = [];
      description = "Buttons the agent exposes in Home Assistant, written to commands.toml. They appear only once the agent is connected to MQTT.";
      type = lib.types.listOf (lib.types.submodule {
        options = {
          name = lib.mkOption {
            type = lib.types.str;
            description = "Label shown in Home Assistant.";
          };
          exec = lib.mkOption {
            type = lib.types.str;
            description = "Command line to run. Split on single spaces with no shell and no quoting, so no argument can contain a space.";
          };
          icon = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            example = "mdi:monitor";
            description = "Material Design icon.";
          };
        };
      });
    };

    mqtt = lib.mkOption {
      default = null;
      description = "Broker the agent connects to, written into its preferences.toml before each start. Null leaves MQTT as the agent has it.";
      type = lib.types.nullOr (lib.types.submodule {
        options = {
          server = lib.mkOption {
            type = lib.types.str;
            example = "ssl://mqtt.example.com:8883";
            description = "Broker URI.";
          };
          user = lib.mkOption {
            type = lib.types.str;
            description = "Broker username.";
          };
          passwordFile = lib.mkOption {
            type = lib.types.str;
            description = "Runtime path of a file holding the broker password, kept out of the Nix store.";
          };
        };
      });
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [(lib.hm.assertions.assertPlatform "services.hassAgent" pkgs lib.platforms.linux)];

    home.packages = [cfg.package];

    xdg.configFile."go-hass-agent/commands.toml" = lib.mkIf (cfg.buttons != []) {source = commandsFile;};

    systemd.user.services.hass-agent = {
      Unit = {
        Description = "Home Assistant Agent";
        Wants = ["network-online.target"];
        After = ["network-online.target" "nss-lookup.target"];
        # The agent reads commands.toml only at startup.
        X-Restart-Triggers = lib.mkIf (cfg.buttons != []) [commandsFile];
      };

      Service = {
        Type = "simple";
        ExecStartPre = lib.mkIf (cfg.mqtt != null) (lib.escapeShellArgs [
          (lib.getExe mqttPreferences)
          cfg.mqtt.server
          cfg.mqtt.user
          cfg.mqtt.passwordFile
        ]);
        ExecStart = "${lib.getExe cfg.package} ${args} run";
        Restart = "always";
        RestartSec = 30;
      };

      Install.WantedBy = ["default.target"];
    };
  };
}
