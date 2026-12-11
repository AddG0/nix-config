# shellcheck shell=bash
# Runs Baballonia from a writable mirror of the store copy, since its calibration writes into the app's own folders; ./package.nix fills in the paths.
app=@app@
mirror=${XDG_DATA_HOME:-$HOME/.local/share}/baballonia/app

if [ "$(cat "$mirror/.store-path" 2>/dev/null)" != "$app" ]; then
  if [ -d "$mirror" ]; then
    find "$mirror" -type d -exec chmod u+w {} +
    rm -rf "$mirror"
  fi
  mkdir -p "$mirror"
  # Real directories, symlinked files; the directories arrive read-only from the store.
  cp -rs "$app/." "$mirror/"
  find "$mirror" -type d -exec chmod u+w {} +
  # .NET takes AppContext.BaseDirectory from the apphost's real path, so it must not point into the store.
  rm "$mirror/Baballonia.Desktop"
  cp "$app/Baballonia.Desktop" "$mirror/"
  # Baballonia registers this with SteamVR, which follows a symlink and would keep a dead store path per update.
  rm "$mirror/manifest.vrmanifest"
  cp "$app/manifest.vrmanifest" "$mirror/"
  # The calibration overlay and trainer write these placeholders.
  find "$mirror" -name temp -type l | while read -r placeholder; do
    rm "$placeholder"
    : >"$placeholder"
  done
  echo "$app" >"$mirror/.store-path"
fi

# It walks its working directory at startup, which from $HOME takes minutes.
cd "$mirror" || exit
# Arguments are dropped: SteamVR's autostart passes one empty argument.
exec @steamRun@ "$mirror/Baballonia.Desktop"
