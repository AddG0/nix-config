# Stylix's Kvantum theme rendered from its own templates, with rounded selections and, while apps are translucent, glass windows.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  theme = "StylixKvantum";
  colors = config.lib.stylix.colors.withHashtag;
  appOpacity = config.stylix.opacity.applications;

  # Kvantum caps item-view frames at 6px, so this is the corner radius; it is also the item padding.
  selectionFrames = lib.genAttrs ["frame.top" "frame.bottom" "frame.left" "frame.right"] (_: "6");

  glassOverrides = lib.optionalAttrs (appOpacity < 1) {
    translucent_windows = "true";
    reduce_window_opacity = toString (builtins.floor ((1 - appOpacity) * 100 + 0.5));
    # Kvantum drops reduced opacity on fractional scales without it.
    noninteger_translucency = "true";
    transparent_dolphin_view = "true";
    # Dolphin paints alternating rows with this over the glass; stylix's opaque base01 gives solid bands.
    "alt.base.color" = lib.custom.colors.withOpacity colors.base02 appOpacity;
  };

  render = template: extension:
    config.lib.stylix.colors {
      # A string template is read as the template text itself, not a path.
      template = builtins.readFile "${inputs.stylix}/modules/qt/${template}";
      inherit extension;
    };

  # Kvantum fades only the window background, then paints the toolbar's solid base01 panel over the glass.
  glassToolbar = lib.optionals (appOpacity < 1) [
    "--expression"
    "/^\\[Toolbar\\]$/,/^\\[/ s/^frame=.*/frame=false/"
    "--expression"
    "/^\\[Toolbar\\]$/a interior=false"
  ];

  sedExpressions = lib.escapeShellArgs (
    lib.concatLists (lib.mapAttrsToList (key: value: ["--expression" "s/^${key}=.*/${key}=${value}/"]) glassOverrides)
    ++ ["--expression" "/^\\[ItemView\\]$/a ${lib.concatStringsSep "\\n" (lib.mapAttrsToList (key: value: "${key}=${value}") selectionFrames)}"]
    ++ glassToolbar
  );
  # The toolbar keys also appear in other sections, so they are checked inside [Toolbar] only.
  toolbarCheck = lib.optionalString (appOpacity < 1) ''
    toolbar=$(sed --quiet '/^\[Toolbar\]$/,/^\[/p' "$dir/${theme}.kvconfig")
    for line in frame=false interior=false; do
      grep --quiet --line-regexp --fixed-strings "$line" <<<"$toolbar" \
        || { echo "stylix's kvconfig template has no [Toolbar] line to set $line" >&2; exit 1; }
    done
  '';
  expectedLines = lib.escapeShellArgs (lib.mapAttrsToList (key: value: "${key}=${value}") (glassOverrides // selectionFrames));

  package = pkgs.runCommandLocal "stylix-kvantum" {} ''
    dir="$out/share/Kvantum/${theme}"
    mkdir --parents "$dir"
    ${lib.getExe pkgs.python3} -I ${./kvantum-rounded-selection.py} \
      ${render "kvantum.svg.mustache" ".svg"} "$dir/${theme}.svg" ${lib.escapeShellArgs [colors.base0D colors.base05]}
    sed ${sedExpressions} ${render "kvconfig.mustache" ".kvconfig"} > "$dir/${theme}.kvconfig"
    for line in ${expectedLines}; do
      grep --quiet --line-regexp --fixed-strings "$line" "$dir/${theme}.kvconfig" \
        || { echo "stylix's kvconfig template has no line to set $line" >&2; exit 1; }
    done
    ${toolbarCheck}
  '';
in {
  qt.kvantum = lib.mkIf (pkgs.stdenv.hostPlatform.isLinux && config.qt.style.name == "kvantum") {
    settings.General.theme = lib.mkForce theme;
    themes = [package];
  };
}
