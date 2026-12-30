{config, ...}: {
  system.defaults.finder = {
    _FXSortFoldersFirst = true;
    _FXShowPosixPathInTitle = true;
    AppleShowAllExtensions = true;
    FXEnableExtensionChangeWarning = false;
    AppleShowAllFiles = true;

    # Search the current folder by default.
    FXDefaultSearchScope = "SCcf";

    QuitMenuItem = true;
    ShowPathbar = true;
    ShowStatusBar = true;
    # Column view (icnv icon, Nlsv list, Flwv gallery).
    FXPreferredViewStyle = "clmv";

    NewWindowTarget = "Other";
    NewWindowTargetPath = "file:///Users/${config.hostSpec.primaryUsername}/home";

    # Nothing on the desktop.
    CreateDesktop = false;
    ShowExternalHardDrivesOnDesktop = false;
    ShowHardDrivesOnDesktop = false;
    ShowMountedServersOnDesktop = false;
    ShowRemovableMediaOnDesktop = false;
  };
}
