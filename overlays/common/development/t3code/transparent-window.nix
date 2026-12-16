# Makes t3code's main window transparent, so a theme whose chrome color carries
# alpha shows the blurred desktop behind it with the text still solid.
# Window opacity rules can't do that: they fade the text too.
#
# Drop once upstream offers a transparent window setting (#51446 was closed as not planned).
#
# Patched in `unwrapped`: see README.md.
_: _final: prev: let
  inherit (prev.lib) escapeShellArg;

  mainWindowBackgroundAnchor = "      backgroundColor: getInitialWindowBackgroundColor(shouldUseDarkColors),\n      ...iconOption,\n";
  mainWindowBackgroundPatch = "      transparent: true,\n      backgroundColor: \"#00000000\",\n      ...iconOption,\n";
  # Would repaint the transparent window opaque on every theme change.
  appearanceRepaintAnchor = "    window.setBackgroundColor(getInitialWindowBackgroundColor(shouldUseDarkColors));\n";
in {
  t3code = prev.t3code.override {
    t3code-unwrapped = prev.t3code.unwrapped.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          substituteInPlace apps/desktop/src/window/DesktopWindow.ts \
            --replace-fail ${escapeShellArg mainWindowBackgroundAnchor} ${escapeShellArg mainWindowBackgroundPatch} \
            --replace-fail ${escapeShellArg appearanceRepaintAnchor} ""
        '';
    });
    # Pinned to avoid a Rust rebuild for an identical binary.
    t3code-resource-monitor = prev.t3code.resourceMonitor;
  };
}
