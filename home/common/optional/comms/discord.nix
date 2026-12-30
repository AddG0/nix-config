# Discord with Vencord (a client mod), recoloured from Stylix and glass when application opacity is below 1.
{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (config.stylix.fonts) sansSerif;
  inherit (config.lib.stylix) colors;
  inherit (import ./_theme-preload.nix {inherit pkgs lib colors;}) cssVariables;
  c = colors.withHashtag;
  recolor = import ./_recolor.nix {inherit lib colors;};
  appOpacity = config.stylix.opacity.applications;
  windowIsGlass = appOpacity < 1;
  themeSelectors = ".theme-light, .theme-dark, .theme-darker, .theme-midnight, .visual-refresh";

  # Discord's current semantic tokens, which Stylix's Vencord theme predates.
  discordColors = let
    a = base: alpha: "${c.${base}}${alpha}";
    shade = pct: "color-mix(in srgb, ${c.base0D} ${toString pct}%, ${c.base00})";
    brandRamp = lib.listToAttrs (map (n: {
      name = "brand-${toString n}";
      value =
        if n <= 345
        then c.base07
        else if n <= 500
        then c.base0D
        else shade (100 - (n - 500) / 5);
    }) [100 130 160 200 230 260 300 330 345 360 400 430 460 500 530 560 600 630 660 700 730 760 800 830 860 900]);
    brandAlphas = lib.listToAttrs (map (n: {
      name = "brand-${toString n}a";
      value = "color-mix(in srgb, ${c.base0D} ${toString n}%, transparent)";
    }) [5 10 15 20 25 30 35 40 45 50 55 60 65 70 75 80 85 90 95]);
  in
    brandRamp
    // brandAlphas
    // {
      "blurple-50" = c.base0D;
      "white" = c.base05;
      "background-brand" = c.base0D;
      "text-default" = c.base05;
      "text-strong" = c.base05;
      "text-subtle" = a "base05" "cc";
      "text-invert" = c.base00;
      "text-overlay-dark" = c.base00;
      "text-overlay-light" = c.base05;
      "text-feedback-critical" = c.base08;
      "text-feedback-info" = c.base0D;
      "text-status-dnd" = c.base08;
      "text-status-idle" = c.base0A;
      "text-status-offline" = a "base05" "99";
      "text-status-online" = c.base0B;
      "text-voice-connected" = c.base0B;
      "text-voice-disconnected" = c.base08;
      "text-voice-speaking" = c.base0B;
      "text-code" = c.base05;
      "icon-default" = c.base05;
      "icon-strong" = c.base05;
      "icon-subtle" = a "base05" "cc";
      "icon-muted" = a "base05" "99";
      "icon-brand" = c.base0D;
      "icon-link" = c.base0D;
      "icon-invert" = c.base00;
      "icon-overlay-dark" = c.base00;
      "icon-overlay-light" = c.base05;
      "icon-feedback-critical" = c.base08;
      "icon-feedback-info" = c.base0D;
      "icon-feedback-notification" = c.base08;
      "icon-feedback-positive" = c.base0B;
      "icon-feedback-warning" = c.base0A;
      "icon-status-dnd" = c.base08;
      "icon-status-idle" = c.base0A;
      "icon-status-offline" = a "base05" "99";
      "icon-status-online" = c.base0B;
      "icon-voice-connected" = c.base0B;
      "icon-voice-disconnected" = c.base08;
      "icon-voice-muted" = c.base08;
      "icon-voice-speaking" = c.base0B;
      "interactive-text-default" = a "base05" "cc";
      "interactive-text-hover" = c.base05;
      "interactive-text-active" = c.base05;
      "interactive-icon-default" = a "base05" "cc";
      "interactive-icon-hover" = c.base05;
      "interactive-icon-active" = c.base05;
      "interactive-background-default" = a "base02" "80";
      "interactive-background-hover" = c.base02;
      "interactive-background-active" = c.base03;
      "interactive-background-selected" = c.base03;
      "interactive-accent-background-default" = a "base0D" "33";
      "interactive-accent-background-hover" = a "base0D" "66";
      "interactive-accent-background-active" = a "base0D" "99";
      "interactive-accent-background-selected" = a "base0D" "66";
      "background-mod-muted" = a "base02" "80";
      "background-mod-normal" = c.base02;
      "background-mod-strong" = c.base03;
      "background-scrim" = a "base01" "b8";
      "background-scrim-lightbox" = a "base01" "eb";
      "background-feedback-critical" = a "base08" "14";
      "background-feedback-info" = a "base0D" "14";
      "background-feedback-notification" = c.base08;
      "background-feedback-positive" = a "base0B" "14";
      "background-feedback-warning" = a "base0A" "14";
      "background-code-addition" = a "base0B" "1f";
      "background-code-deletion" = a "base08" "1f";
      "background-voice-muted" = a "base08" "1f";
      "border-muted" = c.base02;
      "border-subtle" = c.base02;
      "border-normal" = c.base03;
      "border-strong" = c.base04;
      "border-focus" = c.base0D;
      "border-feedback-critical" = c.base08;
      "border-feedback-info" = c.base0D;
      "border-feedback-positive" = c.base0B;
      "border-feedback-warning" = c.base0A;
      "border-voice-muted" = a "base08" "1f";
      "control-primary-background-default" = c.base0D;
      "control-primary-background-hover" = c.base07;
      "control-primary-background-active" = c.base07;
      "control-primary-border-default" = c.base0D;
      "control-primary-border-hover" = c.base07;
      "control-primary-border-active" = c.base07;
      "control-primary-text-default" = c.base00;
      "control-primary-text-hover" = c.base00;
      "control-primary-text-active" = c.base00;
      "control-primary-icon-default" = c.base00;
      "control-primary-icon-hover" = c.base00;
      "control-primary-icon-active" = c.base00;
      "control-secondary-background-default" = c.base02;
      "control-secondary-background-hover" = c.base03;
      "control-secondary-background-active" = c.base03;
      "control-secondary-border-default" = c.base02;
      "control-secondary-border-hover" = c.base03;
      "control-secondary-border-active" = c.base03;
      "control-secondary-text-default" = c.base05;
      "control-secondary-text-hover" = c.base05;
      "control-secondary-text-active" = c.base05;
      "control-secondary-icon-default" = c.base05;
      "control-secondary-icon-hover" = c.base05;
      "control-secondary-icon-active" = c.base05;
      "control-icon-only-background-hover" = c.base02;
      "control-icon-only-background-active" = c.base03;
      "control-icon-only-border-hover" = "transparent";
      "control-icon-only-border-active" = "transparent";
      "control-icon-only-icon-default" = a "base05" "cc";
      "control-icon-only-icon-hover" = c.base05;
      "control-icon-only-icon-active" = c.base05;
      "input-background-default" = c.base01;
      "input-background-error-default" = a "base08" "14";
      "input-border-default" = c.base02;
      "input-border-hover" = c.base03;
      "input-border-active" = c.base0D;
      "input-border-error-default" = c.base08;
      "card-background-default" = c.base01;
      # Discord's elevation tokens (popouts, menus, cards, embeds); base01 is base16's popup role.
      "background-surface-high" = c.base01;
      "background-surface-higher" = c.base01;
      "background-surface-highest" = c.base01;
      "background-floating" = c.base01;
      "card-border-default" = c.base02;
      "card-primary-pressed-bg" = c.base02;
      "card-secondary-bg" = c.base02;
      "card-secondary-pressed-bg" = c.base03;
      "chat-background" = c.base00;
      "chat-border" = c.base02;
      "chat-text-muted" = a "base05" "99";
      "button-danger-background-disabled" = a "base08" "80";
      "scrollbar-auto-scrollbar-color-thumb" = c.base02;
      "scrollbar-auto-scrollbar-color-track" = "transparent";
    };
  # Vencord's renderer.js runs in Discord's page, so the recolour rides along at its end.
  vencordRecolored = pkgs.runCommand "vencord-recolored" {nativeBuildInputs = [pkgs.nodejs];} ''
    cp -r ${pkgs.vencord} $out
    chmod u+w $out/renderer.js
    cat >> $out/renderer.js <<'EOF'

    {
      const el = document.createElement("style");
      el.id = "nix-recolor";
      const attach = () => document.head.prepend(el);
      document.head ? attach() : addEventListener("DOMContentLoaded", attach);
      ${recolor} (css) => { el.textContent = css; });
    }
    EOF
    node --check $out/renderer.js
  '';

  # The body takes stylix's app opacity; everything painted over it goes clear so alphas don't stack.
  glassCss = lib.optionalString windowIsGlass ''
    /* Discord's Nitro-theme hooks paint the main panes; popout and modal containers keep their own solid background. */
    ${themeSelectors} {
      --background-gradient-app-frame: transparent !important;
      --background-gradient-chat: transparent !important;
      --background-gradient-high: transparent !important;
    }
    html, #app-mount, #app-mount [class^="app_"], #app-mount [class*=" app_"],
    nav[class*="guilds_"], [class^="wrapper_"]:has(> [class^="tree_"]) { background: transparent !important; }
    [class^="sidebar_"]:has([class^="sidebarList_"])::after { background: transparent !important; }
    /* The Friends page re-sets a solid background-color after its gradient hook. */
    [class^="container_"]:has([class^="peopleColumn_"]) { background: transparent !important; }
    /* Theme classes can precede container_; the private var also paints the title's overflow fade. */
    :is([class^="container_"], [class*=" container_"])[class*=" themed_"] { background: transparent !important; --__header-bar-background: transparent !important; }
    /* Nitro themes drop this fade above the chat input too. */
    [class*="formWithLoadedChatInput_"]::before { content: unset !important; }
    /* Full-window settings layers (channel, server) cover the app with their own solid layer. */
    [class^="layer_"]:has([class^="standardSidebarView_"]), [class^="standardSidebarView_"],
    [class^="standardSidebarView_"] [class^="contentRegion_"],
    [class^="standardSidebarView_"] [class*="contentRegionScroller_"] { background: transparent !important; }
    [class^="standardSidebarView_"] [class*="sidebarRegionScroller_"] { background: ${lib.custom.colors.withOpacity c.base01 appOpacity} !important; }
    body { background: ${lib.custom.colors.withOpacity c.base00 appOpacity} !important; }
    /* The date and "New" divider labels hide their rule line with this hook's colour. */
    [class^="divider_"] > [class^="content_"] { background: ${c.base00} !important; }
  '';

  discord = pkgs.discord.override {
    withVencord = true;
    vencord = vencordRecolored;
  };
in {
  home.packages =
    # On Darwin, Discord is a homebrew cask: its updater forces host updates that can't replace a nix bundle.
    lib.optionals pkgs.stdenv.hostPlatform.isLinux [discord];

  # Stylix's Vencord theme reads fonts from an unset `--font`; its own selectors must be matched to override it.
  xdg.configFile."Vencord/settings/quickCss.css".text = ''
    :root { --font: "${sansSerif.name}"; }
    ${cssVariables themeSelectors discordColors}
    /* Elevated fills share base01, so these selection and hover states step up to base02 to still read. */
    [class*="pillItemSelected_"] { background-color: var(--background-mod-normal) !important; }
    [class*="dismissButton_"]:hover { background-color: var(--interactive-background-hover) !important; }
    ${glassCss}
  '';

  # Vencord rewrites settings.json itself, so merge keys in rather than own the file.
  home.activation.vencordPlugins = let
    plugins = [
      "VolumeBooster"
      "ShikiCodeblocks"
      "UserVoiceShow"
      "MessageLogger"
      "ClearURLs"
      "CallTimer"
      "PlatformIndicators"
      "ViewRaw"
      "ImageZoom"
      "FixYoutubeEmbeds"
      "NoReplyMention"
    ];
  in
    lib.hm.dag.entryAfter ["writeBoundary"] ''
      f="${config.xdg.configHome}/Vencord/settings/settings.json"
      tmp=$(mktemp)
      { [ -f "$f" ] && cat "$f" || echo '{}'; } | ${lib.getExe pkgs.jq} --argjson p '${builtins.toJSON plugins}' \
        --argjson transparent ${lib.boolToString windowIsGlass} \
        'reduce $p[] as $n (.; .plugins[$n].enabled = true)
          | .transparent = $transparent
          | .enabledThemes = ((.enabledThemes // []) + ["stylix.theme.css"] | unique)' > "$tmp"
      run mkdir -p "$(dirname "$f")"
      run mv "$tmp" "$f"
    '';
}
