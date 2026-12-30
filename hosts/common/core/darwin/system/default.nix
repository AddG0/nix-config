# macOS system settings: Touch ID sudo, screen lock, Nix app aliases and `defaults`.
# By hand, no option here: turn off ctrl+arrow space switching (Keyboard Shortcuts > Mission Control), it conflicts with neovim.
{
  pkgs,
  config,
  lib,
  ...
}: {
  imports = lib.custom.scanPaths ./.;

  security.pam.services.sudo_local = {
    touchIdAuth = true;
    watchIdAuth = true;
  };

  system = {
    activationScripts = {
      # Lock on display sleep; macOS ignores `defaults` for this since Ventura, but System Events can set it.
      postActivation.text = ''
        if ! sudo -u ${config.system.primaryUser} /usr/sbin/sysadminctl -screenLock status 2>&1 | grep -q 'delay is immediate'; then
          echo "setting screen lock to immediate..."
          launchctl asuser "$(id -u ${config.system.primaryUser})" sudo -u ${config.system.primaryUser} /usr/bin/osascript \
            -e 'tell application "System Events" to set require password to wake of security preferences to true' \
            || echo "warning: failed to set screen lock to immediate for ${config.system.primaryUser}" >&2
        fi

        # Apply the double-click title bar behavior (fill, zoom, or minimize)
        sudo -u ${config.system.primaryUser} defaults write -g AppleActionOnDoubleClick -string "fill" \
          || echo "warning: failed to set AppleActionOnDoubleClick for ${config.system.primaryUser}" >&2

        # activateSettings -u will reload the settings from the database and apply them to the current session,
        # so we do not need to logout and login again to make the changes take effect.
        sudo -u ${config.system.primaryUser} /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u \
          || echo "warning: activateSettings -u failed for ${config.system.primaryUser}" >&2
      '';

      # Finder aliases, not symlinks: Spotlight and Launchpad skip symlinked apps.
      applications.text = let
        env = pkgs.buildEnv {
          name = "system-applications";
          paths = config.environment.systemPackages;
          pathsToLink = ["/Applications"];
        };
      in
        pkgs.lib.mkForce ''
          system_apps="/Applications/Nix Apps"
          rm -rf "$system_apps"
          mkdir -p "$system_apps"

          find ${env}/Applications -maxdepth 1 -type l -exec readlink '{}' + |
          while read -r source; do
            name=$(basename "$source")
            ${pkgs.mkalias}/bin/mkalias "$source" "$system_apps/$name"
          done
        '';
    };

    defaults = {
      menuExtraClock.Show24Hour = false;

      NSGlobalDomain = {
        "com.apple.swipescrolldirection" = true; # natural scrolling
        # No beep on the volume keys.
        "com.apple.sound.beep.feedback" = 0;

        AppleInterfaceStyle = "Dark";

        # Full keyboard control: Tab reaches every control.
        AppleKeyboardUIMode = 3;
        ApplePressAndHoldEnabled = true; # holding a letter offers accents instead of repeating it

        # Units of 15 ms; 15 and 2 are the fastest the Settings sliders reach.
        InitialKeyRepeat = 15;
        KeyRepeat = 3;

        NSAutomaticCapitalizationEnabled = true;
        NSAutomaticDashSubstitutionEnabled = true;
        NSAutomaticPeriodSubstitutionEnabled = true;
        NSAutomaticQuoteSubstitutionEnabled = true;
        NSAutomaticSpellingCorrectionEnabled = true;
        NSNavPanelExpandedStateForSaveMode = true;
        NSNavPanelExpandedStateForSaveMode2 = true;

        _HIHideMenuBar = lib.mkDefault false;

        # Drag a window from anywhere with cmd + ctrl + click.
        NSWindowShouldDragOnGesture = true;
      };

      # `defaults` nix-darwin has no option for; see https://github.com/yannbertrand/macos-defaults.
      CustomUserPreferences = {
        ".GlobalPreferences" = {
          # Switching to an app moves to a space holding one of its windows.
          AppleSpacesSwitchOnActivate = true;
        };
        NSGlobalDomain = {
          # Web Inspector in web views' context menus.
          WebKitDeveloperExtras = true;
          "com.apple.mouse.linear" = true; # no pointer acceleration
        };
        # No .DS_Store files on network or USB volumes.
        "com.apple.desktopservices" = {
          DSDontWriteNetworkStores = true;
          DSDontWriteUSBStores = true;
        };
        "com.apple.spaces" = {
          # false gives each display its own spaces.
          "spans-displays" = false;
        };
        # Keep desktop items and widgets visible, and don't reveal the desktop on a wallpaper click.
        "com.apple.WindowManager" = {
          EnableStandardClickToShowDesktop = 0;
          StandardHideDesktopIcons = 0;
          HideDesktop = 0;
          StageManagerHideWidgets = 0;
          StandardHideWidgets = 0;
        };
        "com.apple.screencapture" = {
          location = "~/Desktop";
          type = "png";
        };
        "com.apple.AdLib" = {
          allowApplePersonalizedAdvertising = false;
        };
        # Photos stays closed when a device is plugged in.
        "com.apple.ImageCapture".disableHotPlug = true;
        "com.apple.print.PrintingPrefs" = {
          # The printer app quits once its jobs finish.
          "Quit When Finished" = true;
        };
      };

      loginwindow = {
        GuestEnabled = false;
        SHOWFULLNAME = true;
      };
    };
  };
}
