# go-hass-agent: this machine as a Home Assistant device, with display on/off buttons over MQTT.
# First run: `go-hass-agent register` with a long-lived token (HA profile → Security), then `systemctl --user enable --now hass-agent`.
{
  config,
  inputs,
  lib,
  ...
}: let
  dpms = lib.getExe config.desktop.session.dpmsCommand;
  host = config.hostSpec.hostName;
  mqttPassword = "hass-agent/mqtt/${host}";
in {
  sops.secrets.${mqttPassword}.sopsFile = "${inputs.nix-secrets}/users/${config.home.username}/personal.yaml";

  systemd.user.services.hass-agent.Unit.After = ["sops-nix.service"];

  services.hassAgent = {
    enable = true;
    mqtt = {
      server = "ssl://mqtt.${config.hostSpec.domain}:8883";
      user = host;
      passwordFile = config.sops.secrets.${mqttPassword}.path;
    };
    buttons = [
      {
        name = "Displays off";
        exec = "${dpms} off";
        icon = "mdi:monitor-off";
      }
      {
        name = "Displays on";
        exec = "${dpms} on";
        icon = "mdi:monitor";
      }
    ];
  };
}
