# The Beyond Utility (headset settings app, Windows under Proton) only accepts a Windows SteamVR folder, so point it at a stub in ~/steamvr_win.
# Fill the stub once, about 500 MB: mkdir -p ~/steamvr_win && NIXPKGS_ALLOW_UNFREE=1 nix run nixpkgs#steamcmd --impure -- +@ShutdownOnFailedCommand 1 +@sSteamCmdForcePlatformType windows +force_install_dir "$HOME/steamvr_win" +login anonymous +app_update 250820 validate +quit
{
  config,
  lib,
  pkgs,
  ...
}: let
  user = config.home.username;
in {
  # Never symlink its driver into SteamVR's drivers/: the Windows DLL shadows the external_drivers entry (SteamVR-for-Linux#610).
  home.activation.bigscreenBeyondUtilitySteamVRPath = lib.hm.dag.entryAfter ["writeBoundary"] ''
    SETTINGS="$HOME/.local/share/Steam/steamapps/common/Bigscreen Beyond Driver/bin/beyond_settings.json"
    TARGET='Z:\home\${user}\steamvr_win'
    if [ -f "$SETTINGS" ]; then
      current=$(${pkgs.jq}/bin/jq -r '.steamvr_path' "$SETTINGS")
      if [ "$current" != "$TARGET" ]; then
        tmp=$(mktemp)
        ${pkgs.jq}/bin/jq --arg p "$TARGET" '.steamvr_path = $p' "$SETTINGS" > "$tmp"
        run mv "$tmp" "$SETTINGS"
      fi
    fi
  '';
}
