#
# First-time setup (once per machine):
#
#   1. Get a Home Assistant access token
#      Open your Home Assistant in a browser (same URL you use day-to-day —
#      e.g. http://homeassistant.local:8123, your LAN IP, or Nabu Casa URL).
#      Click your profile avatar (bottom-left) → Security tab →
#      Long-Lived Access Tokens → Create Token. Copy it immediately.
#
#   2. Register this device
#        go-hass-agent register
#      It will ask for the same HA URL and the token from step 1.
#
#   3. Start it
#        systemctl --user enable --now hass-agent
#
#   4. (Optional) Keep running without being logged in
#        sudo loginctl enable-linger $USER
#
#   5. MQTT controls (volume, suspend, lock, the buttons below) connect as
#      the host's broker user, with its password at hass-agent/mqtt/<host> in
#      the user's personal.yaml.
#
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
