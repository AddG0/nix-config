# Plasma 6 as a desktop session: SDDM unless greetd is in charge, and KWallet unlocked at login.
{
  config,
  lib,
  pkgs,
  ...
}: {
  services = {
    desktopManager.plasma6.enable = true;

    # A host running other desktops too keeps greetd, which offers Plasma as one of its sessions.
    displayManager.sddm.enable = !config.services.greetd.enable;

    displayManager.sddm.wayland.enable = true;
  };

  desktops.sessions.plasma = {
    displayName = "Plasma";
    desktopNames = ["KDE"];
    command = "${pkgs.kdePackages.plasma-workspace}/libexec/plasma-dbus-run-session-if-needed ${pkgs.kdePackages.plasma-workspace}/bin/startplasma-wayland";
    stop = "busctl --user call org.kde.Shutdown /Shutdown org.kde.Shutdown logout";
  };

  # nixpkgs sets this with mkDefault, so another desktop's plain definition would drop Plasma's portals.conf.
  xdg.portal.configPackages = [pkgs.kdePackages.plasma-workspace];

  security.pam.services = {
    sddm.kwallet.enable = lib.mkIf config.services.displayManager.sddm.enable true;
    greetd.kwallet = lib.mkIf config.services.greetd.enable {
      enable = true;
      forceRun = true; # Required for greetd since it's not detected as a graphical session
    };
    kscreenlocker.kwallet.enable = lib.mkIf config.services.desktopManager.plasma6.enable true;
  };

  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    kate
  ];

  environment.systemPackages = with pkgs; [
    # Fixes "Could not register app ID: App info not found for 'org.kde.kioclient'" (https://bugs.kde.org/show_bug.cgi?id=512650).
    (makeDesktopItem {
      name = "org.kde.kioclient";
      desktopName = "KDE Kioclient (compat)";
      exec = "kioclient %u";
      noDisplay = true;
    })
    kdePackages.kcalc # calculator
    kdePackages.kcharselect # special character picker
    kdePackages.kcolorchooser # color picker
    kdePackages.kolourpaint # paint program
    kdePackages.ksystemlog # system log viewer
    kdePackages.sddm-kcm # SDDM's page in System Settings
    kdiff3 # compares and merges files or directories
    kdePackages.isoimagewriter # writes ISOs to USB sticks
    kdePackages.partitionmanager # disks, partitions and file systems
    hardinfo2 # system information and benchmarks
    wayland-utils # wayland-info
    wl-clipboard # wl-copy and wl-paste
    kdePackages.spectacle # screenshots
    kdePackages.plasma-nm # network applet, also the captive portal handler
  ];
}
