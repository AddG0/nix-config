{
  lib,
  pkgs,
  ...
}: {
  imports = lib.flatten [
    (lib.custom.scanPaths ./.)
  ];

  home.packages = with pkgs; [
    pam-reattach # Touch ID for sudo inside tmux
    utm # virtual machines
  ];

  # Sparkle (the auto-updater many macOS apps bundle) triggers a macOS approval popup on every store path change.
  home.activation.disableSparkleUpdates = lib.hm.dag.entryAfter ["writeBoundary"] ''
    for app_dir in /Applications "$HOME/Applications" "$HOME/Applications/Home Manager Apps" "$HOME/Applications/Nix"; do
      [ -d "$app_dir" ] || continue
      for app in "$app_dir"/*.app; do
        [ -d "$app/Contents/Frameworks/Sparkle.framework" ] || continue
        bundle_id=$(defaults read "$app/Contents/Info" CFBundleIdentifier 2>/dev/null) || continue
        run defaults write "$bundle_id" SUEnableAutomaticChecks -bool false
      done
    done
  '';
}
