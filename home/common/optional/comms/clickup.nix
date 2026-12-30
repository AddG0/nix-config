# ClickUp desktop recoloured from Stylix through a preload script, plus its MCP server for code assistants.
{
  config,
  pkgs,
  lib,
  ...
}: let
  inherit (config.stylix.fonts) sansSerif;
  inherit (config.lib.stylix) colors;
  inherit (lib.custom.colors) mix muted textOn textOnCss withOpacity;
  c = colors.withHashtag;
  inherit (import ./_theme-preload.nix {inherit pkgs lib colors;}) cssVariables themePreload;
  appOpacity = config.stylix.opacity.applications;
  glass = color: withOpacity color appOpacity;
  accentTint = num: den: mix c.base00 c.base0D num den;
  insightTint = accent: "linear-gradient(270.98deg, ${mix c.base00 accent 1 4} -20.08%, ${mix c.base00 accent 1 8} 70.89%)";

  # ClickUp's semantic tokens, mapped from its dark theme; recolor.js retints the palette ramps they fall back to.
  clickupColors = {
    "cu-font-family" = ''"${sansSerif.name}", sans-serif'';
    "cu-background-main" = c.base00;
    "cu-background-main-dark" = c.base00;
    "cu-background-main-hover" = c.base01;
    "cu-background-main-hover-strong" = c.base02;
    "cu-background-main-pressed" = c.base02;
    "cu-background-elevated" = c.base01;
    "cu-background-elevated-hover" = c.base02;
    "cu-background-elevated-pressed" = c.base02;
    "cu-background-subtle" = c.base01;
    "cu-background-subtle-offset" = c.base01;
    "cu-background-subtle-hover" = c.base02;
    "cu-background-subtle-pressed" = c.base03;
    "cu-background-strong" = c.base02;
    "cu-background-on-main" = c.base02;
    "cu-background-on-main-hover" = c.base02;
    "cu-background-on-main-pressed" = c.base03;
    "cu-background-on-subtle" = c.base02;
    "cu-background-on-subtle-hover" = c.base03;
    "cu-background-on-subtle-pressed" = c.base03;
    "cu-background-menu" = c.base01;
    "cu-background-tooltip" = c.base02;
    "cu-simple-bar-v4-background" = c.base01;
    "cu-background-danger" = c.base08;
    "cu-background-notification" = c.base08;
    "cu-background-success" = c.base0B;
    "cu-background-warning" = c.base0A;
    # Teams insight banners: a dark tint of the accent under the accent's text; retinting ClickUp's deep gradient flattens both to one colour.
    "cu-teams-priority-danger-gradient" = insightTint c.base08;
    "cu-teams-priority-danger-text" = c.base08;
    "cu-teams-priority-warning-gradient" = insightTint c.base09;
    "cu-teams-priority-warning-text" = c.base09;
    "cu-teams-priority-success-gradient" = insightTint c.base0B;
    "cu-teams-priority-success-text" = c.base0B;
    # The primary set is the user's ClickUp theme colour; the theme and button tokens chain from it.
    "cu-background-primary" = c.base0D;
    "cu-background-primary-dark" = c.base0D;
    "cu-background-primary-hover" = mix c.base0D c.base05 1 5;
    "cu-background-primary-pressed" = mix c.base0D c.base00 1 5;
    "cu-background-primary-disabled" = accentTint 1 2;
    "cu-background-primary-subtle" = accentTint 1 5;
    "cu-background-primary-on-subtle" = accentTint 3 10;
    "cu-background-primary-on-subtle-hover" = accentTint 2 5;
    "cu-content-primary" = c.base0D;
    "cu-content-on-primary" = c.base00;
    "cu-content-on-theme" = c.base00;
    "cu-border-primary" = c.base0D;
    "cu-border-primary-focus" = c.base0D;
    "cu-border-primary-hover" = c.base0D;
    "cu-border-primary-low-contrast" = accentTint 1 2;
    "cu-effect-primary" = accentTint 2 5;
    "cu-link-primary" = c.base0D;
    "cu-link-primary-hover" = mix c.base0D c.base05 1 3;
    "cu-content-default" = c.base05;
    "cu-content-secondary" = (muted c).text;
    "cu-content-tertiary" = (muted c).ui;
    "cu-content-placeholder" = (muted c).ui;
    "cu-content-disabled" = c.base03;
    "cu-content-danger" = c.base08;
    "cu-content-success" = c.base0B;
    "cu-content-warning" = c.base0A;
    "cu-border-default" = c.base02;
    "cu-border-low-contrast" = c.base01;
    "cu-border-high-contrast" = c.base03;
    "cu-border-hover" = c.base03;
    "cu-border-input" = c.base03;
    "cu-border-input-hover" = c.base04;
    "cu-border-danger" = c.base08;
  };

  # The data-table hosts (List views, My Tasks, Connections) and the item hubs (Docs, Dashboards, ...) each share one layout.
  dataTables = ":is(cu-dashboard-table.dashboard-router-outlet, cu-my-work-core, cu-connections-page)";
  itemHubs = ":is(cu-view-item-hub-docs, cu-view-item-hub-dashboards, cu-view-item-hub-whiteboards, cu-view-item-hub-forms, cu-view-item-hub-clips)";

  # Glass by selector, not token: background-main also paints modals, popovers and tiles.
  shellGlass = ''
    html { background: transparent !important; }
    body { background: ${glass c.base00} !important; }
    .cu-dashboard__router-outlet-container-main-background, .cu2-views-bar_v3, .cu-sidebar-v3,
    .cu-simple-bar__container.sidebar-v3 .cu-simple-bar__body,
    .cu-manager2__body-inner-wrapper, .cu-manager2__body-inner, .location-header, .location-header .left,
    .location-header .right, cu-canvas-header, cu-location-overview-dashboard-view,
    cu-grid-layout, cu-canvas-container, gridstack.cu-grid, .board-view, cu3-board-group-header, .board-group__viewport { background: transparent !important; }
    /* The views bar's overflow fade ends in solid base00, a dark strip after the last view tab. */
    .cu2-views-bar__views .float-container::before { background: none !important; }
    /* The pane fakes its rounded corners with an 8px spread in solid base00, a blip at each corner on glass. */
    .cu-manager2__body-inner-wrapper > .cu-manager2__body-corners::before, .cu-manager2__body-inner-wrapper > .cu-manager2__body-corners::after { box-shadow: none !important; }
    /* Without those caps, the square inner clip lets the sidebar's glass tint poke past the rounded corner. */
    .cu-manager2__body-inner-wrapper > .cu-manager2__body-inner { border-radius: inherit !important; }
  '';
  # Chat and its chat-core lists (Posts, Replies, Assigned Comments, Chat Activity).
  chatGlass = ''
    /* Chat has no stable class names; these match its CSS-module names without the build hash. */
    cu-chat-core [class*="_chatShell_"], cu-chat-core [class*="_chatRoomItems_"],
    cu-chat-core [class*="_chatRoomItemsList_"], cu-chat-core [class*="_chatEditorInner_"] { background: transparent !important; }
    /* The message list fades its last 12px into solid base00, a dark band above the composer. */
    cu-chat-core [class*="_chatRoomItems_"]::after { background: none !important; }
    /* The "New" marker hides its divider line with a solid base00 box, a dark block beside the pill on glass. */
    [class*="_unreadMarkerText_"] { background: transparent !important; }
    /* Posts, Replies, Assigned Comments and Chat Activity are chat-core lists, so they sit on the glass like chat. */
    cu-chat-core [class*="_chatRoomHeader_"], cu-chat-core [class*="_chatRoomItemsContainer_"] > [class*="_container_"],
    cu-chat-core [class*="_chatRoomItemsContainer_"] > [class*="_container_"] > [class*="_contentWrapper_"],
    cu-chat-core [class*="_chatRoomItemsContainer_"] > [class*="_container_"] > [class*="_contentWrapper_"] > [class*="_list_"],
    cu-chat-core [class*="_chatRoomItemsContainer_"] > [class*="_container_"] [class*="_editorWrapper_"],
    cu-chat-core [class*="_chatThreadsOverview_"], cu-chat-core [class*="_chatThreadsOverviewContainer_"] > [class*="_bodyWrapper_"],
    cu-chat-core [class*="_threadOverviewCard_"], cu-chat-core [class*="_bodyWrapper_"] > [class*="_bodyContainer_"],
    cu-chat-core [class*="_bodyContainer_"] [class*="_filterAndSearchRow_"], cu-chat-core [class*="_bodyContainer_"] [class*="_itemWrapperInner_"],
    cu-chat-core [class*="_listWrapper_"] [class*="_list_"], cu-chat-core [class*="_listWrapper_"] [class*="_list_"] > div { background: transparent !important; }
    /* The post composer's Title field keeps an input fill the Channel and Type rows don't have. */
    .comment-bar-post-compose-header__title-input .cu-editable__input { background: transparent !important; }
    /* Card hovers paint an opaque fill, a dark slab on glass; they lift to base02 like the Inbox. */
    cu-chat-core [class*="_listWrapper_"] [class*="_card_"]:not([class*="_active_"]) { --chat-mention-card-background: transparent !important; }
    cu-chat-core [class*="_listWrapper_"] [class*="_card_"]:is(:hover, :focus-visible):not([class*="_active_"]) { --chat-mention-card-background: ${c.base02} !important; }
  '';
  inboxGlass = ''
    /* The Inbox is a list, so its rows sit on the glass like chat rather than in solid date-group cards. */
    .cowork-layout__content:has(cu3-notifications), cu3-notifications.notifications-layout, cu3-notifications .notifications-list-scroll { background: transparent !important; }
    cu3-notifications .date-group__list { box-shadow: none !important; }
    cu3-notifications .date-group__list .row:not(:hover):not(.row--selected) { background: transparent !important; }
    /* Truncation fades end in solid base00, dark ticks on glass; titles already ellipsize. */
    cu3-notifications span.content::after, cu3-notifications cu3-notification-preview-content::after { background: none !important; }
    /* The Inbox tab strip and comment chips paint base00, dark blocks on glass. */
    cu3-notifications-top-header-tabs.tabs, cu3-notifications cu3-truncated-comment > .button:not(:hover) { background: transparent !important; }
    cu3-notifications-top-header-tabs .tab:not(.active)::before { background: ${glass c.base01} !important; }
  '';
  hubPageGlass = ''
    /* Brain, the AI hub, Skills/Artifacts/Workflows, Spaces, Teams, Goals and Timesheets paint a base00 page under their tiles. */
    cu-ai-hub-page, cu-ai-hub-shell, cu-app-solution-shell, cu-app-solution-shell .lae-layout-host, cu-app-solution-shell lae-layout-canvas.is-surface,
    cu-app-solution-shell cu-task-entity-hub-header, cu-app-solution-shell .cu-data-table__empty, cu-spaces-manager, cu-spaces-manager .spaces-top-bar,
    cu-teams-pulse .page-content, .cu-goals__header, .cu-goals__body, cu-time-hub-header { background: transparent !important; }
    /* Their header glow and title shimmer fade into solid base00. */
    cu-ai-hub-page::before, :is(cu-ai-hub-page, cu-ai-hub-shell) [class*="ai-hub-header__"]::after { background: none !important; }
    /* The selected prompt tab fakes concave corners with a solid base00 spread, a dark blip at its foot. */
    cu-ai-hub-shell .tab.selected::before, cu-ai-hub-shell .tab.selected::after { box-shadow: none !important; }
    /* The prompt bar's inner field is base00 inside a base01 pill; clearing it would expose the AI gradient it masks. */
    .cu-prompt-bar__surface .refinement-prompt-wrapper__form-input-wrapper { background: ${c.base01} !important; }
  '';
  dataTableGlass = ''
    /* Data tables are lists: rows, headers, group headers and the My Work cards around them sit on the glass, cards keeping their border. */
    ${dataTables} .vgt-row { --vgt-row-bg: transparent !important; --cu-data-table-header-bg: transparent !important; }
    ${dataTables} .vgt-row:is([data-row-kind="cells"], [data-row-kind="createTaskCells"]):is(:hover, .vgt-row--hovered):not(.virtuoso-row-selected) { --vgt-row-bg-current: ${c.base02} !important; background-color: ${c.base02} !important; }
    ${dataTables} :is(cu-virtual-group-header, .cu-virtual-group-header, cu-task-list-header-toggle, cu-virtual-create-task-row, .cu-dashboard-table__scroll),
    cu-my-work-core :is(cu-canvas-card, cu-card, .tab-panel, .inbox-section__header) { background: transparent !important; }
    ${dataTables} :is(cu-virtual-division-header, cu-virtual-division-description, cu-virtual-division-description .cu-editor) { background: transparent !important; }
    /* Pinned rows float over the rows scrolling under them, so they fill once the table scrolls. */
    @keyframes clickup-glass-pinned-fill { to { background-color: ${c.base00}; } }
    ${dataTables} :is(.vgt-pinned.vgt-row, .vgt-row--full:has(cu-virtual-division-header, cu-virtual-division-description)) { animation: clickup-glass-pinned-fill step-end both; animation-timeline: scroll(nearest block); animation-range: 0px 1px; }
    /* Sticky columns float over the cells under them, so they fill on wide tables and while scrolled sideways. */
    ${dataTables} .vgt-h-scrolled-end .vgt-frozen-cols--end > * { background: ${c.base00} !important; }
    ${dataTables} .vgt-h-scrolled-end .vgt-row:is(:hover, .vgt-row--hovered):not(.virtuoso-row-selected) .vgt-frozen-cols--end > * { background: ${c.base02} !important; }
    ${dataTables} .vgt-h-scrolled-end .vgt-row.virtuoso-row-selected .vgt-frozen-cols--end > * { background: linear-gradient(var(--vgt-row-selected-bg), var(--vgt-row-selected-bg)), ${c.base00} !important; }
    /* 40px is the frozen add-column cell at the row's end. */
    ${dataTables} .vgt-h-scrolled-end .vgt-row--full { background-image: linear-gradient(to left, ${c.base00} 40px, transparent 40px) !important; }
    ${dataTables} .vgt-h-scrolled .vgt-row { --vgt-row-bg: ${c.base00} !important; }
    /* Connections paints its start column base00 even unscrolled, a dark band on glass. */
    ${dataTables} .vgt-h-overflow:not(.vgt-h-scrolled) .vgt-row :is(.vgt-frozen-cols, .vgt-frozen-cols > .vgt-cell-fixed) { background: transparent !important; }
    ${dataTables} .vgt-h-scrolled .vgt-row:is(:hover, .vgt-row--hovered):not(.virtuoso-row-selected) .vgt-frozen-cols > * { background: ${c.base02} !important; }
  '';
  itemHubGlass = ''
    /* The item hubs are lists too; their header, filter bar and template tiles paint base00. */
    ${itemHubs}, ${itemHubs} :is(.cu-hub-widget-header, .cu-hub-bar, cu-widget-filters, cu-widget-quick-filters, cu-template-card) { background: transparent !important; }
    ${itemHubs} .cdk-row:not(.cdk-no-data-row, .selected):is(:hover, :focus-within, :has(.menu-open), :has(.cu-dropdown_open)) { background-color: ${c.base02} !important; }
    ${itemHubs} cdk-header-row::before { background: none !important; }
    ${itemHubs} cu-widget-filters::before { box-shadow: none !important; }
    /* Sticky section headers stay clear at rest and fill only while stuck over scrolled content. */
    ${itemHubs} :is(.cu-hub-widget-header, cu-widget-filters), cu-my-work-core .cu-accordion__toggle_sticky { container-type: scroll-state; }
    @container scroll-state(stuck: top) {
      ${itemHubs} :is(.cu-hub-widget-header .cu-hub-bar, cu-widget-filters cu-widget-quick-filters), cu-my-work-core .cu-accordion__toggle_sticky .inbox-section__header { background: ${c.base00} !important; }
    }
  '';
  docGlass = ''
    /* A doc stacks a base02 frame and base00 page, scroller and editor under its text; in a modal they are its only fill. */
    :is(.cu-dashboard-doc-container__content, .cu-dashboard-doc-container__topbar, .cu-dashboard-doc-container__main-container,
    .cu-dashboard-doc-container__scroll-container, .cu-dashboard-doc-container__scroll-container .cu-editor.ql-container):not(.cu-modal *) { background: transparent !important; }
  '';
  whiteboardGlass = ''
    /* tldraw paints its board base00; the toolbars float over it and stay solid. */
    :is(.tldrawContainer, .tldrawContainer .tl-background):not(.cu-modal *) { background: transparent !important; }
    /* Its base03 grid dots vanish on glass, so they step a sixth of the way from base04 to the text colour. */
    .tldrawContainer:not(.cu-modal *) .tl-grid-dot { fill: ${mix c.base04 c.base05 1 6} !important; }
  '';
  settingsGlass = ''
    /* Settings is a full-window page: its panes, page header and section labels paint base00/base01; the setting groups stay solid cards. */
    :is(.cu-sts__main, .cu-sts__main-scroll, .cu-sts__aside-scroll, .cu-sts__main .cu3-page-header__frame, .cu-sts__aside .cu-nav-sts__heading-caps):not(cu3-modal *) { background: transparent !important; }
    .cu-sts__aside:not(cu3-modal *) { background: ${glass c.base01} !important; }
    /* Its scroll fades end in solid base01, dark bands at the pane's top and bottom on glass. */
    :is(.cu-sts__aside-scroll, .cu-nav-sts__header):not(cu3-modal *)::after { background: none !important; }
    .cu-sts__main cu-team-users-settings-v4-header:not(cu3-modal *) { background: transparent !important; }
  '';
  rightSidebarGlass = ''
    /* The docked right panel (a profile, say) is a sidebar, so it lifts like the left one; its activity feed and Tasks tab are lists on the glass. */
    cu-right-sidebar:not(.fixed) > .cu-right-sidebar:not(.full-screen) > .container:not(.is-task-view-open) { background: ${glass c.base01} !important; }
    .cu-right-sidebar :is(cu-user-profile-block, cu-user-profile-header-v2, cu-user-profile-activity, .cu-user-profile-block__activity, cu-activity-list,
    .cu-activity-list__date, .cu-activity-list__body-item, .cu-activity-list__header-wrapper, .cu-activity-list__header, .cu-comment__body,
    cu-my-work-tabs, .inbox-section__header) { background: transparent !important; }
    /* Its date, item and task-section headers are sticky, so they fill only while stuck over what scrolls under them. */
    .cu-right-sidebar :is(.cu-activity-list__date, .cu-activity-list__header-wrapper, .cu-accordion__toggle_sticky) { container-type: scroll-state; }
    @container scroll-state(stuck: top) {
      .cu-right-sidebar :is(.cu-activity-list__date-label, .cu-activity-list__header, .cu-accordion__toggle_sticky .inbox-section__header) { background: ${c.base00} !important; }
    }
  '';
  controlsGlass = ''
    /* Outline buttons fill with the page colour, a dark tile on glass; clear shows the same surface on solid ones. */
    :where(button, a)[cu3button][cu3-type="outline"]:not(:hover, :active, .menu-open, [class*="--tinted"]) { background-color: transparent !important; }
    /* Grid rows hover to opaque base01, a dark slab on glass; they lift to base02 like the other lists. */
    .ag-row:is(:hover, .ag-row-hover):not(.ag-row-selected, .ag-full-width-row, .ag-row-last) { background-color: ${c.base02} !important; }
  '';
  sidebarGlass = ''
    /* Every nested sidebar layer paints this token, so it is cleared inside and painted once here. */
    .cu-nav-sidebar__container { --cu-global-sidebar-background: transparent !important; background: ${glass c.base01} !important; }
    .app-nav-rail, .cu-simple-bar__container.sidebar-v3 .cu-simple-bar__container-inner { background: ${glass c.base01} !important; }
  '';
  glassCss = lib.optionalString (appOpacity < 1) (lib.concatStrings [shellGlass chatGlass inboxGlass hubPageGlass dataTableGlass itemHubGlass docGlass whiteboardGlass settingsGlass rightSidebarGlass controlsGlass sidebarGlass]);

  # ClickUp declares its tokens on body and re-declares them on forced-scheme islands, so the map lands on both.
  clickupCss = ''
    ${cssVariables "body, [class*=\"cu3-color-scheme-\"]" clickupColors}
    /* Counters take on-dark text, which assumes ClickUp's deep red; on a scheme's own red, pick by contrast. */
    cu3-counter.notification { --cu3-counter-color: ${textOn c c.base08} !important; }
    /* Status tags, link-preview pills, solid chips and group headers take on-dark text over their own colour, so the pick happens at runtime. */
    .tag { --link-mention-tag-content-color: ${textOnCss c "var(--link-mention-tag-background-color, var(--cu-content-placeholder))"} !important; }
    cu3-chip.emphasis-solid { --chip-ink: ${textOnCss c "var(--chip-surface)"} !important; }
    /* The badge's status icon and progress ring take the indicator colour, light for dark fills; they follow the badge's readable text instead. */
    .status-badge .status-indicator-icon { color: inherit !important; }
    .status-badge [class*="__dcb_--status-indicator-status-color"] { --status-indicator-status-color: currentcolor !important; }
    /* The task view's status pill fills with its own text colour and labels it white; currentcolor here reads that fill. */
    .cu-status-button-badge__body:not(.icon-only, .open, .simple-open) .cu-status-button-badge__label { color: ${textOnCss c "currentcolor"} !important; }
    /* Avatar initials sit in a span with their own on-dark class; they follow the avatar's paired text instead. */
    .cu-avatar [class*="__dcb_color_var---cu-content-on-dark-"] { color: inherit !important; }
    cu-status-group-header { --status-group-header-label-color: ${textOnCss c "var(--status-group-header-background-color)"} !important; --status-group-header-indicator-color: var(--status-group-header-label-color) !important; }
    /* ClickUp re-declares the sidebar token on its router outlet and flyout, so the body map can't reach it and recolor's grey ramp fills it. */
    :is(.cu-nav-sidebar__container, .flyout) { --cu-global-sidebar-background: ${c.base01} !important; }
    /* The rail re-declares its active-tile token, so the body map can't reach it; the accent icon needs the selection colour, not near-white. */
    :is(.cu-simple-bar, .cu-simple-bar__item_active) { --sidebar-item-background-selected: ${c.base02} !important; }
    /* The new-web-build toast nags to reload; ClickUp loads the latest build on its next start anyway. */
    cu-new-build-toast { display: none !important; }
    /* Grids style their scrollbars but not the corner where both meet, which Chromium then paints white. */
    .vgt-scroller::-webkit-scrollbar-corner { background: transparent !important; }
    ${glassCss}
  '';

  clickupThemePreload = themePreload {
    name = "clickup";
    css = clickupCss;
    # Some avatars carry their user colour as an inline style, out of recolor's stylesheet reach.
    inlineFills = ".cu-avatar[style*=\"background\"]";
  };
in {
  assertions = [(lib.hm.assertions.assertPlatform "tools.clickup" pkgs lib.platforms.linux)];
  home.packages = lib.optionals pkgs.stdenv.hostPlatform.isLinux [(pkgs.clickup.withPreloadScripts [clickupThemePreload])];

  programs.code-assistant-profiles = {
    addons.clickup.mcpServers.clickup = {
      type = "remote";
      url = "https://mcp.clickup.com/mcp";
    };
    profiles.default.include = [config.programs.code-assistant-profiles.addons.clickup];
  };
}
