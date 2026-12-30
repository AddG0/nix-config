# Hyprland from the input of hy3 (i3-like tiling plugin), so they always match; nixpkgs ships them out of sync and the plugin then refuses to load.
{inputs, ...}: final: prev: let
  inherit (final.stdenv.hostPlatform) system;
in
  prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
    hyprland = inputs.hy3.inputs.hyprland.packages.${system}.hyprland;
    hyprlandPlugins =
      (prev.hyprlandPlugins or {})
      // {
        hy3 = inputs.hy3.packages.${system}.hy3;
      };
  }
