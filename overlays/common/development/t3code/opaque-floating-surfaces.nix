# Keeps t3code's floating surfaces (route modal, dialogs, menus, toasts, composer) solid when a glass theme clears the canvas.
#
# Drop the modal and glass-utility parts once upstream stops deriving them from --background, and the composer part once its backdrop blur works in a transparent window.
#
# Patched in `unwrapped`: see README.md.
_: _final: prev: let
  inherit (prev.lib) escapeShellArg;

  # The Settings route modal.
  routeModalAnchor = "overflow-hidden bg-background max-sm:pt-(--app-modal-top-inset)";
  routeModalPatch = "overflow-hidden bg-popover max-sm:pt-(--app-modal-top-inset)";
  # dialog-glass, surface-glass and alert-glass: dialogs, the command palette, glass buttons and alerts.
  glassTintAnchor = "color-mix(in srgb, var(--background) var(--glass-opacity), transparent)";
  glassTintPatch = "var(--popover)";
  # dropdown-glass: menus, dropdowns and toasts.
  dropdownTintAnchor = "  background: color-mix(\n    in srgb,\n    var(--popover) 18%,\n    color-mix(in srgb, var(--popover) var(--glass-opacity), transparent)\n  );";
  dropdownTintPatch = "  background: var(--popover);";
  # The composer card floats over the messages; its backdrop blur doesn't take in the transparent window.
  composerAnchor = "bg-(--chat-composer-glass-surface)/(--glass-opacity)";
  composerPatch = "bg-(--chat-composer-glass-surface)";
  # Their fallback where backdrop-filter is unsupported.
  glassFallbackAnchor = "background: var(--background) !important;";
  glassFallbackPatch = "background: var(--popover) !important;";
in {
  t3code = prev.t3code.override {
    t3code-unwrapped = prev.t3code.unwrapped.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          substituteInPlace apps/web/src/components/AppRouteModal.tsx \
            --replace-fail ${escapeShellArg routeModalAnchor} ${escapeShellArg routeModalPatch}
          substituteInPlace apps/web/src/index.css \
            --replace-fail ${escapeShellArg glassTintAnchor} ${escapeShellArg glassTintPatch} \
            --replace-fail ${escapeShellArg glassFallbackAnchor} ${escapeShellArg glassFallbackPatch} \
            --replace-fail ${escapeShellArg dropdownTintAnchor} ${escapeShellArg dropdownTintPatch}
          substituteInPlace apps/web/src/components/chat/ComposerSurface.tsx \
            --replace-fail ${escapeShellArg composerAnchor} ${escapeShellArg composerPatch}
        '';
    });
    # Pinned to avoid a Rust rebuild for an identical binary.
    t3code-resource-monitor = prev.t3code.resourceMonitor;
  };
}
