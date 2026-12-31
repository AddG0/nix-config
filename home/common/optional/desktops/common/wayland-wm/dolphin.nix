# Dolphin for Wayland compositors: Places sidebar, Stylix glass and KDE file-manager defaults.
{
  pkgs,
  config,
  lib,
  osConfig ? null,
  ...
}: let
  home = config.home.homeDirectory;
  inherit (config.lib.stylix) colors;
  c = colors.withHashtag;
  appOpacity = config.stylix.opacity.applications;

  # Kvantum can't lift KIO's transparent Places view; its forced-opaque comment field gets a lighter base02.
  glassStylesheet = pkgs.writeText "dolphin-glass.qss" ''
    KFilePlacesView { background-color: rgba(${colors.base01-rgb-r}, ${colors.base01-rgb-g}, ${colors.base01-rgb-b}, ${toString appOpacity}); border-radius: 12px; }
    QPlainTextEdit { background-color: ${c.base02}; }
  '';
  withGlass = config.stylix.enable && config.qt.style.name == "kvantum" && appOpacity < 1;

  # Hand-built XBEL (bookmark XML) until plasma-manager can set Places (nix-community/plasma-manager#330); GUI reordering won't persist.
  places =
    [
      {
        title = "Home";
        href = "file://${home}";
        icon = "user-home";
        system = true;
      }
      {
        title = "Desktop";
        href = "file://${home}/Desktop";
        icon = "user-desktop";
      }
      {
        title = "Documents";
        href = "file://${home}/Documents";
        icon = "folder-documents";
      }
      {
        title = "Downloads";
        href = "file://${home}/Downloads";
        icon = "folder-download";
      }
      {
        title = "Music";
        href = "file://${home}/Music";
        icon = "folder-music";
      }
      {
        title = "Pictures";
        href = "file://${home}/Pictures";
        icon = "folder-pictures";
      }
      {
        title = "Videos";
        href = "file://${home}/Videos";
        icon = "folder-videos";
      }
      {
        title = "Templates";
        href = "file://${home}/Templates";
        icon = "folder-templates";
      }
      {
        title = "Public";
        href = "file://${home}/Public";
        icon = "folder-public";
      }
      {
        title = "Projects";
        href = "file://${home}/Projects";
        icon = "folder-development";
      }
    ]
    ++ config.dolphin.extraPlaces
    ++ [
      {
        title = "Network";
        href = "remote:/";
        icon = "folder-network";
        system = true;
      }
      {
        title = "Trash";
        href = "trash:/";
        icon = "user-trash";
        system = true;
      }
      {
        title = "Recent Files";
        href = "recentlyused:/files";
        icon = "document-open-recent";
        system = true;
      }
      {
        title = "Recent Locations";
        href = "recentlyused:/locations";
        icon = "folder-open-recent";
        system = true;
      }
    ];

  mkBookmark = i: p: ''
    <bookmark href="${p.href}">
     <title>${p.title}</title>
     <info>
      <metadata owner="http://freedesktop.org">
       <bookmark:icon name="${p.icon}"/>
      </metadata>
      <metadata owner="http://www.kde.org">
       <ID>0/${toString i}</ID>${lib.optionalString (p.system or false) ''

      <isSystemItem>true</isSystemItem>''}
      </metadata>
     </info>
    </bookmark>'';

  userPlacesXbel = ''
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE xbel>
    <xbel xmlns:bookmark="http://www.freedesktop.org/standards/desktop-bookmarks" xmlns:kdepriv="http://www.kde.org/kdepriv" xmlns:mime="http://www.freedesktop.org/standards/shared-mime-info">
     <info>
      <metadata owner="http://www.kde.org">
       <kde_places_version>4</kde_places_version>
       <withRecentlyUsed>true</withRecentlyUsed>
       <withBaloo>true</withBaloo>
      </metadata>
     </info>
    ${lib.concatStringsSep "\n" (lib.imap0 mkBookmark places)}
    </xbel>
  '';

  extractHereDesktop = ''
    [Desktop Entry]
    Type=Service
    X-KDE-ServiceTypes=KonqPopupMenu/Plugin
    MimeType=application/zip;application/x-tar;application/x-bzip-compressed-tar;application/x-gzip;application/x-xz;application/x-7z-compressed;
    Actions=extractHere
    X-KDE-Priority=TopLevel

    [Desktop Action extractHere]
    Name=Extract Here
    Icon=package-extract
    Exec=ark --batch --extract "%F" "%D"
  '';

  dolphinDeps = with pkgs.kdePackages; [
    kio # KDE's file and network access layer
    kdf # free-space bar / disk usage in the status area
    kio-fuse # mounts remote KIO locations as FUSE so non-KIO apps can open them
    kio-extras # extra protocol workers, incl. sftp:// / smb:// / mtp://
    kio-admin # admin:// protocol to edit files as root
    qtwayland # Qt Wayland platform plugin, required under Hyprland
    plasma-integration # native KDE file dialogs + platform theme
    plasma-desktop # provides knetattach ("Add Network Folder" wizard)
    kdegraphics-thumbnailers
    qtsvg # SVG rendering for icons and thumbnails
    kservice # .desktop/mimetype lookup for "Open With" + service menus
    ffmpegthumbs
    qtmultimedia # backend for audio/video previews
    ark # archiver behind the "Extract Here" service menu
  ];

  wrappedDolphin = pkgs.symlinkJoin {
    name = "dolphin-wrapped";
    # Joined, plasma-desktop's share/plasma becomes file symlinks KPackage rejects, crashing plasmashell.
    paths = [pkgs.kdePackages.dolphin] ++ lib.remove pkgs.kdePackages.plasma-desktop dolphinDeps;
    buildInputs = [pkgs.makeWrapper];
    postBuild = let
      qtPluginPaths = builtins.concatStringsSep ":" (map (p: "${p}/lib/qt-6/plugins") dolphinDeps);
      dataDirs = builtins.concatStringsSep ":" (map (p: "${p}/share") ([pkgs.shared-mime-info pkgs.kdePackages.breeze-icons] ++ dolphinDeps));
      iconThemePkg = config.stylix.icons.package;
    in ''
      for exe in $out/bin/dolphin; do
        wrapProgram "$exe" \
          --prefix PATH : "${pkgs.kdePackages.plasma-desktop}/bin" \
          --prefix QT_PLUGIN_PATH : "${qtPluginPaths}" \
          --prefix XDG_DATA_DIRS : "${lib.optionalString (iconThemePkg != null) "${iconThemePkg}/share:"}${dataDirs}" \
          --prefix LD_LIBRARY_PATH : "${pkgs.pipewire}/lib"${lib.optionalString withGlass " --add-flags \"-stylesheet ${glassStylesheet}\""}
      done
    '';
  };
in {
  options.dolphin.extraPlaces = lib.mkOption {
    type = lib.types.listOf lib.types.attrs;
    default = [];
    description = "Places sidebar entries ({title, href, icon}) inserted before Network.";
  };

  config = {
    xdg.mimeApps = {
      defaultApplications = {
        "inode/directory" = "org.kde.dolphin.desktop";
        "application/zip" = "org.kde.ark.desktop";
        "application/x-tar" = "org.kde.ark.desktop";
        "application/x-bzip-compressed-tar" = "org.kde.ark.desktop";
        "application/x-gzip" = "org.kde.ark.desktop";
        "application/x-xz" = "org.kde.ark.desktop";
        "application/x-7z-compressed" = "org.kde.ark.desktop";
        "application/x-rar" = "org.kde.ark.desktop";
      };
    };

    # Without it, "Open With" is empty under Hyprland.
    xdg.configFile."menus/applications.menu".source = "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";

    xdg.configFile."kservices5/ServiceMenus/extracthere.desktop".text = extractHereDesktop;

    # Plasma owns kdeglobals where it is installed, and its icon theme follows stylix there.
    xdg.configFile."kdeglobals" = lib.mkIf (!(osConfig.services.desktopManager.plasma6.enable or false) && config.stylix.icons.dark != null) {
      text = ''
        [Icons]
        Theme=${config.stylix.icons.dark}
      '';
    };

    # The "Small" status bar paints a solid tooltip panel; full width paints none, so it sits on the glass.
    xdg.configFile."dolphinrc".text = ''
      [General]
      ShowStatusBar=FullWidth

      [UiSettings]
      ColorScheme=*

      [PreviewSettings]
      Plugins=appimagethumbnail,audiothumbnail,blenderthumbnail,comicbookthumbnail,cursorthumbnail,djvuthumbnail,ebookthumbnail,exrthumbnail,directorythumbnail,fontthumbnail,imagethumbnail,jpegthumbnail,kraorathumbnail,windowsexethumbnail,windowsimagethumbnail,mobithumbnail,opendocumentthumbnail,gsthumbnail,rawthumbnail,svgthumbnail,ffmpegthumbs
      EnableRemoteFolderThumbnail=true
      MaximumSize=21474836480
      MaximumRemoteSize=21474836480
    '';

    xdg.dataFile."user-places.xbel".text = userPlacesXbel;

    home.packages = [wrappedDolphin];

    wayland.windowManager.hyprland.settings = {
      bind = [(lib.custom.hyprland.bind "CTRL + ALT + f" (lib.custom.hyprland.exec "dolphin"))];
      # KIO file-operation progress; its title tracks the job, so match the first one
      window_rule = [
        {
          match = {
            class = "^(org\\.kde\\.dolphin)$";
            initial_title = "^(Copying|Creating directory|Deleting|Examining|Mounting|Moving|Renaming|Transferring|Unmounting) — Dolphin$";
          };
          float = true;
        }
      ];
    };
    programs.niri.settings.binds."Ctrl+Alt+F".action.spawn = "dolphin";
  };
}
