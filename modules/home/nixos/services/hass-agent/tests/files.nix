{
  pkgs,
  lib,
  ...
}: let
  # Stand in for the home-manager options the module writes to.
  stubs = {
    options = {
      assertions = lib.mkOption {
        type = lib.types.listOf lib.types.anything;
        default = [];
      };
      home.packages = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [];
      };
      xdg.configFile = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = {};
      };
      systemd.user.services = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = {};
      };
    };
  };

  evalWith = module:
    (lib.evalModules {
      specialArgs = {inherit pkgs;};
      modules = [../default.nix stubs module];
    })
    .config;

  withButtons = evalWith {
    services.hassAgent = {
      enable = true;
      buttons = [
        {
          name = "Displays off";
          exec = "/bin/session-dpms off";
          icon = "mdi:monitor-off";
        }
        {
          name = "Ping";
          exec = "/bin/true";
        }
      ];
    };
  };
  noButtons = evalWith {services.hassAgent.enable = true;};
  withMqtt = evalWith {
    services.hassAgent = {
      enable = true;
      mqtt = {
        server = "ssl://mqtt.example.com:8883";
        user = "demon";
        passwordFile = "/run/secrets/mqtt";
      };
    };
  };

  mqttPreferences = lib.getExe (pkgs.callPackage ../mqtt-preferences.nix {});
  preStart = withMqtt.systemd.user.services.hass-agent.Service.ExecStartPre;

  commandsFile = withButtons.xdg.configFile."go-hass-agent/commands.toml".source;
  expected = builtins.toJSON {
    button = [
      {
        name = "Displays off";
        exec = "/bin/session-dpms off";
        icon = "mdi:monitor-off";
      }
      {
        name = "Ping";
        exec = "/bin/true";
      }
    ];
  };
  triggers = withButtons.systemd.user.services.hass-agent.Unit.X-Restart-Triggers;
in
  pkgs.runCommand "hass-agent-test" {nativeBuildInputs = [pkgs.remarshal pkgs.jq];} ''
    set -euo pipefail

    fail() {
      echo "$1" >&2
      exit 1
    }

    echo "writes no commands.toml when no buttons are declared"
    [ ${toString (builtins.length (builtins.attrNames noButtons.xdg.configFile))} -eq 0 ] \
      || fail "commands.toml written with no buttons"

    echo "renders each button as a [[button]] entry in order"
    actual=$(toml2json ${commandsFile} | jq -cS .)
    [ "$actual" = "$(jq -cS . <<<${lib.escapeShellArg expected})" ] \
      || fail "commands.toml does not match the declared buttons: $actual"

    echo "restarts the agent when the buttons change"
    [ ${lib.escapeShellArg (toString triggers)} = ${lib.escapeShellArg (toString commandsFile)} ] \
      || fail "hass-agent unit does not restart on commands.toml changes"

    echo "leaves the agent's MQTT settings alone when mqtt is unset"
    [ ${lib.boolToString (noButtons.systemd.user.services.hass-agent.Service ? ExecStartPre)} = false ] \
      || fail "ExecStartPre set with no mqtt configured"

    echo "writes the broker, user and password file into the preferences before each start"
    [ ${lib.escapeShellArg preStart} = ${lib.escapeShellArg "${mqttPreferences} ssl://mqtt.example.com:8883 demon /run/secrets/mqtt"} ] \
      || fail "unexpected ExecStartPre: ${preStart}"

    touch $out
  ''
