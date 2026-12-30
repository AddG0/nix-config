# Slack desktop recoloured from Stylix through a preload script, glass when application opacity is below 1.
{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (config.stylix.fonts) monospace sansSerif;
  inherit (config.lib.stylix) colors;
  c = colors.withHashtag;
  rgb = n: "${colors."${n}-rgb-r"},${colors."${n}-rgb-g"},${colors."${n}-rgb-b"}";
  inherit (import ./_theme-preload.nix {inherit pkgs lib colors;}) cssVariables themePreload;
  appOpacity = config.stylix.opacity.applications;
  glass = color: lib.custom.colors.withOpacity color appOpacity;

  # Slack's colour tokens (sk_* take bare "r,g,b" triplets); mapped from its dark theme.
  slackColors = {
    "TextyTheme-wysiwyg-border-color" = c.base03;
    "TextyTheme-send-bg" = c.base0B;
    "TextyTheme-send-bg-hover" = c.base0C;
    "TextyTheme-send-fg" = c.base00;
    "sk_foreground_max" = rgb "base05";
    "sk_foreground_high" = rgb "base05";
    "sk_foreground_mid" = rgb "base05";
    "sk_foreground_low" = rgb "base05";
    "sk_foreground_soft" = rgb "base05";
    "sk_foreground_min" = rgb "base05";
    "sk_foreground_max_solid" = rgb "base05";
    "sk_foreground_high_solid" = rgb "base04";
    "sk_foreground_mid_solid" = rgb "base04";
    "sk_foreground_low_solid" = rgb "base03";
    "sk_foreground_soft_solid" = rgb "base02";
    "sk_foreground_min_solid" = rgb "base02";
    "sk_primary_background" = rgb "base00";
    "sk_primary_foreground" = rgb "base05";
    "sk_inverted_background" = rgb "base05";
    "sk_inverted_foreground" = rgb "base00";
    "sk_highlight" = rgb "base0D";
    "sk_highlight_accent" = rgb "base0D";
    "sk_highlight_hover" = rgb "base07";
    "dt_color-base-pry" = c.base00;
    "dt_color-base-sec" = c.base00;
    "dt_color-base-ter" = c.base01;
    "dt_color-base-inv-pry" = c.base02;
    "dt_color-content-pry" = c.base05;
    "dt_color-content-sec" = "${c.base05}cc";
    "dt_color-content-ter" = "${c.base05}99";
    "dt_color-content-hgl-1" = c.base0D;
    "dt_color-content-hgl-2" = c.base0B;
    "dt_color-content-hgl-3" = c.base0A;
    "dt_color-content-imp" = c.base08;
    "dt_color-otl-pry" = c.base03;
    "dt_color-otl-sec" = c.base02;
    "dt_color-otl-ter" = c.base01;
    "dt_color-theme-base-pry" = c.base0D;
    "dt_color-theme-base-sec" = c.base02;
    "dt_color-theme-base-inv-pry" = c.base01;
    "dt_color-theme-base-inv-sec" = c.base02;
    "dt_color-theme-base-hgl-1" = c.base0D;
    "dt_color-theme-content-pry" = c.base05;
    "dt_color-theme-content-sec" = "${c.base05}cc";
    "dt_color-theme-content-ter" = c.base00;
    "dt_color-theme-content-hgl-1" = c.base00;
    "dt_color-theme-content-inv-pry" = c.base05;
    "dt_color-theme-content-inv-sec" = "${c.base05}cc";
    "dt_color-theme-content-inv-ter" = "${c.base05}99";
    "dt_color-theme-surf-pry" = "${c.base02}80";
    "dt_color-theme-surf-sec" = "${c.base02}80";
    "dt_color-theme-surf-ter" = c.base01;
    "dt_color-theme-surf-inv-pry" = "${c.base02}80";
    "dt_color-theme-surf-inv-sec" = c.base01;
    "dt_color-theme-surf-inv-ter" = "${c.base02}80";
    "dt_color-theme-otl-pry" = c.base02;
    "dt_color-theme-otl-inv-pry" = c.base02;
    # Boot skeleton tokens, set inline from the workspace's cached theme before the client loads.
    "dt_color-plt-bootPrimary-5" = rgb "base00";
    "dt_color-plt-bootHighlight1-0" = rgb "base01";
  };

  # By selector, not token: the background tokens also paint menus, modals and popovers, which stay opaque.
  glassCss = lib.optionalString (appOpacity < 1) ''
    html, body { background: transparent !important; }
    .p-theme_background { background: ${glass c.base00} !important; }
    .p-client, .p-ia4_client .p-view_contents--primary, .p-ia4_client .p-view_contents--secondary,
    .p-ia4_client .p-view_contents--split, .p-ia4_client .p-view_contents.p-view_contents--color-base-sec,
    .p-window_layout_wrapper .p-view_contents--primary, .p-window_layout_wrapper .p-view_contents--secondary,
    .p-window_layout_wrapper .p-view_contents--split, .p-view_header, .p-view_header__actions,
    .p-message_pane .c-message_list:not(.c-virtual_list--scrollbar),
    .p-message_pane .c-message_list:not(.c-virtual_list--scrollbar)::before,
    .p-message_pane .c-message_list.c-virtual_list--scrollbar > .c-scrollbar__hider,
    .p-message_pane .c-message_list.c-virtual_list--scrollbar > .c-scrollbar__hider::before,
    .p-message_pane .c-message_kit__background:not([class*="c-message_kit__background--"]):not([data-find-in-channel-focused]):not([data-fluid-hover-row="held"]),
    .p-flexpane .c-message_kit__background:not([class*="c-message_kit__background--"]):not([data-find-in-channel-focused]):not([data-fluid-hover-row="held"]),
    .p-flexpane_header,
    .p-workspace__primary_view_footer--float { background: transparent !important; }
    .p-ia4_client .p-view_contents--sidebar, .p-window_layout_wrapper .p-view_contents--sidebar { background: ${glass c.base01} !important; }
    .p-client_workspace__tabpanel { border-color: ${glass c.base01} !important; }
    /* Its rounded-corner caps draw a solid base01 arc, a dark speck inside the panel's square corner on glass. */
    .p-client_workspace__corners { display: none !important; }
    /* Those caps were the only rounding, since Slack squares this panel; round it directly instead. */
    .p-client_workspace__layout--corner_caps > .p-client_workspace__tabpanel { border-radius: 6px !important; }
    /* Outline buttons fill with the page colour, which is invisible on solid panes but a dark pill on glass. */
    :is(.p-view_header, .p-view_sidebar--list--activity_inbox) :is(.c-button--outline, .p-refine_button):not(:hover):not(:active) { background-color: transparent !important; }
    /* Its gradient hid the 8px it overlaps the message list; without it the last message shows behind the composer. */
    .p-workspace__primary_view_footer--float { margin-top: 0 !important; }
    .p-home_header--activity_inbox, .p-view_sidebar--list--activity_inbox,
    .p-view_sidebar--list--activity_inbox [data-qa="activity-item-container"] > [data-activity-row-layout]:not([data-activity-row-selected="true"]):not(:hover) { background-color: transparent !important; }
  '';

  slackCss = ''
    * { font-family: "${sansSerif.name}" !important; }
    code, pre, kbd, samp, tt { font-family: "${monospace.name}", monospace !important; }
    ${cssVariables "*" slackColors}
    .p-theme_background { background: ${c.base00} !important; }
    /* The boot skeleton's sidebar is an inline literal, which recolor.js never sees. */
    .p-client_container_placeholder--sidebar { background-color: ${c.base01} !important; }
    /* Activity paints its selected row with an unmapped highlight token, a pale yellow under light text. */
    [data-qa="activity-item-container"] > [data-activity-row-selected="true"] { background-color: ${c.base02} !important; }
    ${glassCss}
  '';

  slackThemePreload = themePreload {
    name = "slack";
    css = slackCss;
  };

  slackFixed = pkgs.slack.overrideAttrs (oldAttrs: {
    nativeBuildInputs = oldAttrs.nativeBuildInputs ++ [pkgs.asar pkgs.nodejs];
    postInstall =
      (oldAttrs.postInstall or "")
      + ''
        # KDE Wayland matches the desktop file by name, which must be "Slack.desktop"
        mv $out/share/applications/{slack,Slack}.desktop

        asar extract $out/lib/slack/resources/app.asar slack-app
        cat ${slackThemePreload} >> slack-app/dist/preload.bundle.js
        # A syntax error here only shows at runtime, as a renderer crash loop.
        node --check slack-app/dist/preload.bundle.js
        asar pack slack-app $out/lib/slack/resources/app.asar --unpack "*.node"
      '';
  });
in {
  # On Darwin, Slack is a homebrew cask: it needs a stable path for SMAppService.
  home.packages = lib.optionals pkgs.stdenv.hostPlatform.isLinux [slackFixed];
}
