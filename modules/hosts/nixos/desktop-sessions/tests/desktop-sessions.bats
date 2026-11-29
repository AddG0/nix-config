# start-session against rendered entries, and the launcher choosing a desktop by
# the user's default-session file. Each started session writes to $OUT_LOG: its
# arguments, or "<desktop> <XDG_CURRENT_DESKTOP> <XDG_SESSION_DESKTOP>".

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert

  export OUT_LOG=$BATS_TEST_TMPDIR/out.log
  export HOME=$BATS_TEST_TMPDIR/home
  unset XDG_CONFIG_HOME
  choice=$HOME/.config/desktops/default-session
  mkdir -p "${choice%/*}"
}

@test "start-session runs the named session's Exec= with its arguments" {
  run "$startSession" hyprland-uwsm
  assert_success
  assert_equal "$(cat "$OUT_LOG")" $'start\nhyprland.desktop'
}

@test "start-session runs only the entry's first Exec=, not a desktop action's" {
  run "$startSession" with-action
  assert_success
  assert_equal "$(cat "$OUT_LOG")" main
}

@test "start-session refuses a session with no entry, naming it and where it looked" {
  run "$startSession" niri
  assert_failure
  assert_output --partial "no session 'niri' in $sessionsDir"
}

@test "the launcher starts the user's default desktop with its session variables" {
  printf 'niri\n' >"$choice"
  run "$launcher"
  assert_success
  assert_equal "$(cat "$OUT_LOG")" "niri niri niri"
  refute_output --partial "starting plasma"
}

@test "the launcher falls back to the host's desktop when the user has no default, and says why" {
  run "$launcher"
  assert_success
  assert_equal "$(cat "$OUT_LOG")" "plasma KDE plasma"
  assert_output --partial "no default session in $choice; starting plasma"
}

@test "the launcher treats an empty default like a missing one" {
  : >"$choice"
  run "$launcher"
  assert_success
  assert_equal "$(cat "$OUT_LOG")" "plasma KDE plasma"
  assert_output --partial "no default session in $choice; starting plasma"
}

@test "the launcher falls back when the default names no desktop here, naming it and this host's desktops" {
  printf 'gnome\n' >"$choice"
  run "$launcher"
  assert_success
  assert_equal "$(cat "$OUT_LOG")" "plasma KDE plasma"
  assert_output --partial "names 'gnome', not a desktop here (niri, plasma); starting plasma"
}

# A system profile as uwsm leaves it: upstream's entries linked in beside other share folders.
upstream_profile() {
  profile=$BATS_TEST_TMPDIR/profile
  upstream=$BATS_TEST_TMPDIR/upstream/share
  mkdir -p "$upstream/wayland-sessions" "$upstream/xsessions" "$profile/share/applications"
  printf '[Desktop Entry]\nName=Hyprland (uwsm-managed)\nExec=uwsm start hyprland.desktop\n' >"$upstream/wayland-sessions/hyprland-uwsm.desktop"
  printf '[Desktop Entry]\nName=Plasma (X11)\nExec=startplasma-x11\n' >"$upstream/xsessions/plasmax11.desktop"
  touch "$profile/share/applications/steam.desktop"
}

@test "the system profile lists exactly the registered sessions, dropping upstream entries we do not register" {
  upstream_profile
  mkdir "$profile/share/wayland-sessions"
  ln -s "$upstream/wayland-sessions/hyprland-uwsm.desktop" "$profile/share/wayland-sessions/"
  run "$profileSessions" "$profile"
  assert_success
  assert_equal "$(ls "$profile/share/wayland-sessions")" "$(ls "$registeredDir")"
  assert_equal "$(grep '^Exec=' "$profile/share/wayland-sessions/hyprland-uwsm.desktop")" "$(grep '^Exec=' "$registeredDir/hyprland-uwsm.desktop")"
}

@test "a profile session folder linked whole from one package is replaced, not written through" {
  upstream_profile
  ln -s "$upstream/wayland-sessions" "$profile/share/wayland-sessions"
  run "$profileSessions" "$profile"
  assert_success
  assert_equal "$(ls "$upstream/wayland-sessions")" hyprland-uwsm.desktop
  assert_equal "$(ls "$profile/share/wayland-sessions")" "$(ls "$registeredDir")"
}

@test "upstream X sessions leave the profile when none are registered, and other share folders stay" {
  upstream_profile
  ln -s "$upstream/xsessions" "$profile/share/xsessions"
  run "$profileSessions" "$profile"
  assert_success
  assert [ ! -e "$profile/share/xsessions" ]
  assert [ -e "$profile/share/applications/steam.desktop" ]
}
