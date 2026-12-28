# hass-agent-mqtt-preferences against a registered agent's preferences.toml in a temp XDG_CONFIG_HOME.

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert

  export XDG_CONFIG_HOME="$BATS_TEST_TMPDIR/config"
  prefs="$XDG_CONFIG_HOME/go-hass-agent/preferences.toml"
  mkdir -p "$(dirname "$prefs")"
  cat >"$prefs" <<'EOF'
registered = true

[hass]
apiurl = 'https://ha.example.com/api'

[mqtt]
enabled = false
topic_prefix = 'homeassistant'

[sensors.cpu.usage]
disabled = false
update_interval = '10s'
EOF
  printf 's3cret pass\n' >"$BATS_TEST_TMPDIR/password"
}

prefs_get() {
  "$toml2json" "$prefs" | "$jq" -r "$1"
}

@test "turns MQTT on with the given broker, user and password" {
  run "$mqttPreferences" ssl://mqtt.example.com:8883 demon "$BATS_TEST_TMPDIR/password"
  assert_success
  assert_equal "$(prefs_get '.mqtt.enabled')" true
  assert_equal "$(prefs_get '.mqtt.server')" ssl://mqtt.example.com:8883
  assert_equal "$(prefs_get '.mqtt.user')" demon
}

@test "takes the password without the file's trailing newline" {
  "$mqttPreferences" ssl://mqtt.example.com:8883 demon "$BATS_TEST_TMPDIR/password"
  assert_equal "$(prefs_get '.mqtt.password')" 's3cret pass'
}

@test "keeps the agent's registration and other settings" {
  "$mqttPreferences" ssl://mqtt.example.com:8883 demon "$BATS_TEST_TMPDIR/password"
  assert_equal "$(prefs_get '.registered')" true
  assert_equal "$(prefs_get '.hass.apiurl')" https://ha.example.com/api
  assert_equal "$(prefs_get '.mqtt.topic_prefix')" homeassistant
  assert_equal "$(prefs_get '.sensors.cpu.usage.update_interval')" 10s
}

@test "leaves the preferences readable only by their owner" {
  chmod 644 "$prefs"
  "$mqttPreferences" ssl://mqtt.example.com:8883 demon "$BATS_TEST_TMPDIR/password"
  assert_equal "$(stat -c %a "$prefs")" 600
}

@test "adds an [mqtt] table when the preferences have none" {
  "$toml2json" "$prefs" | "$jq" 'del(.mqtt)' >"$BATS_TEST_TMPDIR/no-mqtt.json"
  "$remarshal" --if json --of toml "$BATS_TEST_TMPDIR/no-mqtt.json" >"$prefs"
  "$mqttPreferences" ssl://mqtt.example.com:8883 demon "$BATS_TEST_TMPDIR/password"
  assert_equal "$(prefs_get '.mqtt.server')" ssl://mqtt.example.com:8883
}

@test "replaces a stale password" {
  "$mqttPreferences" ssl://mqtt.example.com:8883 demon "$BATS_TEST_TMPDIR/password"
  printf 'rotated' >"$BATS_TEST_TMPDIR/password"
  "$mqttPreferences" ssl://mqtt.example.com:8883 demon "$BATS_TEST_TMPDIR/password"
  assert_equal "$(prefs_get '.mqtt.password')" rotated
}

@test "fails and leaves the preferences untouched when the password file is missing" {
  before=$(cat "$prefs")
  run "$mqttPreferences" ssl://mqtt.example.com:8883 demon "$BATS_TEST_TMPDIR/absent"
  assert_failure
  assert_equal "$(cat "$prefs")" "$before"
  assert_equal "$(ls "$(dirname "$prefs")")" preferences.toml
}

@test "rejects a call without all three arguments" {
  run "$mqttPreferences" ssl://mqtt.example.com:8883 demon
  assert_failure 2
  assert_output --partial usage
}

@test "does nothing before the agent has registered" {
  rm "$prefs"
  run "$mqttPreferences" ssl://mqtt.example.com:8883 demon "$BATS_TEST_TMPDIR/password"
  assert_success
  assert_output --partial "go-hass-agent register"
  [ ! -e "$prefs" ]
}
