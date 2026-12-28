# `hass-agent-mqtt-preferences SERVER USER PASSWORD_FILE`: sets the [mqtt] table of the agent's preferences.toml.
{
  writeShellApplication,
  coreutils,
  jq,
  remarshal,
}:
writeShellApplication {
  name = "hass-agent-mqtt-preferences";
  runtimeInputs = [coreutils jq remarshal];
  text = ''
    if [ "$#" -ne 3 ]; then
      echo "usage: hass-agent-mqtt-preferences SERVER USER PASSWORD_FILE" >&2
      exit 2
    fi
    server=$1
    user=$2
    password_file=$3

    prefs="''${XDG_CONFIG_HOME:-$HOME/.config}/go-hass-agent/preferences.toml"
    # The agent writes this file when it registers; until then there is nothing to add MQTT to.
    if [ ! -e "$prefs" ]; then
      echo "hass-agent-mqtt-preferences: $prefs does not exist; run 'go-hass-agent register' first" >&2
      exit 0
    fi

    tmp=$(mktemp "$prefs.XXXXXX")
    trap 'rm -f "$tmp"' EXIT
    toml2json "$prefs" \
      | jq --arg server "$server" --arg user "$user" --rawfile password "$password_file" \
        '.mqtt += {enabled: true, server: $server, user: $user, password: ($password | rtrimstr("\n"))}' \
      | json2toml >"$tmp"
    mv "$tmp" "$prefs"
  '';
}
