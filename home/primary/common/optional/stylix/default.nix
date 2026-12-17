{
  pkgs,
  inputs,
  lib,
  config,
  customPkgs,
  ...
}: let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  cursor = config.stylix.cursor;
  useCape = isDarwin && config.stylix.enable && cursor != null;
  appleFonts = inputs.apple-fonts.packages.${pkgs.stdenv.hostPlatform.system};

  # clickgen, which renders XCursor themes, is broken on darwin; the theme is
  # platform-independent data, so take the cached Linux build of the same package.
  linuxCursorPackage =
    inputs.nixpkgs.legacyPackages."${pkgs.stdenv.hostPlatform.parsed.cpu.name}-linux".${lib.getName cursor.package};

  cape = pkgs.runCommand "${cursor.name}.cape" {} ''
    ${lib.getExe customPkgs.xcursor-to-cape} --size ${toString cursor.size} \
      ${linuxCursorPackage}/share/icons/${cursor.name} $out
  '';

  capeFile = "stylix-cursor/cursor.cape";
  capeAgentLabel = "local.stylix-cursor";
  capeAgent = pkgs.writeText "${capeAgentLabel}.plist" (lib.generators.toPlist {escape = true;} {
    Label = capeAgentLabel;
    ProgramArguments = ["${config.home.profileDirectory}/bin/mousecloak" "apply" "${config.xdg.dataHome}/${capeFile}" "--suppress-copyright"];
    RunAtLoad = true;
    LimitLoadToSessionType = "Aqua";
    # mousecloak exits 0 even when the apply fails; its output is the only record.
    StandardOutPath = "${config.home.homeDirectory}/Library/Logs/${capeAgentLabel}.log";
    StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/${capeAgentLabel}.log";
  });
  # Chromium samples a bare window.background for Electron menus; only GTK's state classes mark a real window.
  glassWindowSelectors = lib.concatMapStringsSep ",\n" (state: "window.background.${state}:not(.dialog):not(.messagedialog):not(.dialog-window):not(.popup)") [
    "csd"
    "solid-csd"
    "tiled"
    "tiled-top"
    "tiled-right"
    "tiled-bottom"
    "tiled-left"
    "maximized"
    "fullscreen"
  ];
in {
  imports = [./kvantum.nix];

  # FLAKE-UPDATE: drop once stylix's x11/gtk targets skip darwin; their pointerCursor sub-options make home-manager enable a nameless cursor.
  home.pointerCursor.enable = lib.mkIf isDarwin false;

  # macOS has no cursor themes; mousecloak registers the stylix cursor as a cape
  # for the login session, so the agent re-applies it at every GUI login. The
  # plist names only stable profile paths, so a new cape restarts it in place.
  home.packages = lib.mkIf useCape [customPkgs.mousecape];
  xdg.dataFile = lib.mkIf useCape {${capeFile}.source = cape;};
  home.activation.stylixCursor =
    lib.mkIf useCape
    (lib.hm.dag.entryAfter ["linkGeneration"] (lib.custom.darwinGuiAgentActivation {
      label = capeAgentLabel;
      plist = capeAgent;
      rerunOnSwitch = true;
    }));

  # Material Design 3 theme. Stylix is the top-level theming engine — all visual
  # values (colors, fonts, opacities, cursor) live here so every stylix-aware
  # app (noctalia, KDE, GTK, terminals, etc.) inherits a consistent look.
  #
  # Non-obvious bits:
  #   - RobotoMono's "Nerd Font" build is the patched one; plain roboto-mono
  #     has no icon glyphs.
  #   - Catppuccin's elevation ramp is base02/03/04 (surface0/1/2) — base01 is
  #     `mantle`, *darker* than base00, so it is never a container tone.
  #   - The cursor stays Bibata: material-cursors is XCursor-only, so it loses
  #     hyprcursor rendering.
  #   - Apps go glass at opacity.applications; Qt via ./kvantum.nix, GTK via the CSS below.
  stylix = {
    enable = true;
    image = "${pkgs.kdePackages.plasma-workspace-wallpapers}/share/wallpapers/Nexus/contents/images_dark/5120x2880.png";
    base16Scheme = "${inputs.tt-schemes}/base16/catppuccin-mocha.yaml";
    cursor = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Classic";
      size = 24;
    };
    # macOS pins its UI to San Francisco, so darwin apps follow it instead.
    fonts = {
      sansSerif =
        if isDarwin
        then {
          package = appleFonts.sf-pro;
          name = "SF Pro";
        }
        else {
          package = pkgs.lexend;
          name = "Lexend";
        };
      serif =
        if isDarwin
        then {
          package = appleFonts.ny;
          name = "New York";
        }
        else {
          package = pkgs.lexend;
          name = "Lexend";
        };
      monospace =
        if isDarwin
        then {
          package = appleFonts.sf-mono-nerd;
          name = "SFMono Nerd Font";
        }
        else {
          package = pkgs.nerd-fonts.roboto-mono;
          name = "RobotoMono Nerd Font";
        };
      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };
      sizes = {
        applications = 11;
        terminal = 12;
        desktop = 11;
        popups = 12;
      };
    };
    # Apps, terminal, bar and dock share one glass; popups float over it, so they stay solid.
    opacity = let
      # Opaque: apps then report opaque surfaces, so Hyprland skips redrawing what's behind them (docs/work/desktop-gpu-cost/research.md).
      glass = 1.0;
    in {
      applications = glass;
      # Ghostty applies this to default-bg cells only, hence nvim's transparentBackground below.
      terminal = glass;
      desktop = glass;
      popups = 1.0;
    };
    polarity = "dark";
    # papirus-icon-theme is Linux-only; skip icon theming on Darwin.
    icons = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      enable = true;
      package = pkgs.papirus-icon-theme;
      dark = "Papirus-Dark";
      light = "Papirus-Light";
    };

    targets.nixvim.transparentBackground = {
      main = true;
      signColumn = true;
      numberLine = true;
    };
    # Stylix recolors adw-gtk3 but leaves its shapes alone. Layering the M3
    # shape scale on top keeps stylix the single colour source — a Material GTK
    # theme like orchis would pin the palette to that theme instead.
    targets.gtk.extraCss = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (''
        window, .background { border-radius: 14px; }
        popover, popover > contents, menu, .context-menu { border-radius: 12px; }
        .card, frame, .frame { border-radius: 12px; }

        button, .text-button, .toggle { border-radius: 9999px; }
        button.circular, button.image-button { border-radius: 9999px; }
        switch, switch slider { border-radius: 9999px; }
        radio { border-radius: 9999px; }
        check { border-radius: 2px; }

        /* Filled text field: rounded top, square bottom under the active line. */
        entry, .entry, spinbutton { border-radius: 4px 4px 0 0; }

        scale slider, progressbar progress, progressbar trough,
        levelbar block, scrollbar slider { border-radius: 9999px; }

        notebook > header > tabs > tab { border-radius: 8px 8px 0 0; }
        list > row, .list-row { border-radius: 9999px; }
        /* A pill clamps to a 20px arc and cannot meet a 12px frame corner. */
        frame > list > row { border-radius: 12px; }
        tooltip, tooltip.background { border-radius: 4px; }

      ''
      + lib.optionalString (config.stylix.opacity.applications < 1) ''
        /* Glass: the window carries the opacity; panes over it stay clear so it doesn't stack. */
        ${glassWindowSelectors} { background-color: alpha(@window_bg_color, ${toString config.stylix.opacity.applications}); }
        headerbar, .view:not(:selected), .navigation-sidebar, listview, textview text,
        searchbar > revealer > box, actionbar > revealer > box, tabbar .box { background-color: transparent; }
      '');
  };
}
