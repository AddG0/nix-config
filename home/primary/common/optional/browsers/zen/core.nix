{
  pkgs,
  lib,
  config,
  ...
}: let
  profile = config.programs.zen-browser.profiles.default;
in {
  programs.zen-browser.profiles.default = {
    extensions.packages = with pkgs.firefox-addons; [
      pay-by-privacy # Privacy.com virtual cards
      leechblock-ng # Block time-wasting sites (youtube, reddit, etc) with time limits
      onepassword-password-manager
      steam-database # SteamDB (steamdb.info) price/data overlay on Steam store
      youtube-auto-hd-fps # Force highest available quality on every YouTube video
    ];

    containersForce = true;
    containers = {
      Personal = {
        color = "purple";
        icon = "fingerprint";
        id = 1;
      };
      Work = {
        color = "blue";
        icon = "briefcase";
        id = 2;
      };
    };

    spacesForce = true;
    pinsForce = true;
    # NOTE: container must be set explicitly on each pin to match the workspace's container.
    # zenDefaultUserContextId doesn't reliably assign containers during session restore,
    # causing pins to be invisible in the sidebar.
    pins = {
      # Personal (Main workspace)
      "YouTube" = {
        url = "https://www.youtube.com";
        position = 1000;
        isEssential = true;
        workspace = profile.spaces."Main".id;
        container = profile.containers."Personal".id;
      };
      "Gmail" = {
        url = "https://mail.google.com";
        position = 2000;
        isEssential = true;
        workspace = profile.spaces."Main".id;
        container = profile.containers."Personal".id;
      };
      "Google Calendar" = {
        url = "https://calendar.google.com";
        position = 3000;
        isEssential = true;
        workspace = profile.spaces."Main".id;
        container = profile.containers."Personal".id;
      };
      "Home Assistant" = {
        url = "https://home-assistant.${config.hostSpec.domain}";
        position = 6000;
        workspace = profile.spaces."Main".id;
        container = profile.containers."Personal".id;
      };
      "UniFi" = {
        url = "https://unifi.ui.com";
        position = 7000;
        workspace = profile.spaces."Main".id;
        container = profile.containers."Personal".id;
      };
      "LLM Arena" = {
        url = "https://arena.ai/leaderboard/text/coding";
        position = 8000;
        workspace = profile.spaces."Main".id;
        container = profile.containers."Personal".id;
      };
      "GitLab Groups" = {
        url = "https://gitlab.com/${config.hostSpec.primaryUsername}09";
        position = 9000;
        workspace = profile.spaces."Main".id;
        container = profile.containers."Personal".id;
      };
      "GitHub" = {
        url = "https://github.com";
        position = 10000;
        workspace = profile.spaces."Main".id;
        container = profile.containers."Personal".id;
      };
      "Monarch" = {
        url = "https://app.monarch.com";
        position = 11000;
        workspace = profile.spaces."Main".id;
        container = profile.containers."Personal".id;
      };
      "Self Improvement" = {
        isFolderCollapsed = true;
        editedTitle = true;
        position = 12000;
        workspace = profile.spaces."Main".id;
        container = profile.containers."Personal".id;

        pins."Human Benchmark" = {
          url = "https://humanbenchmark.com";
          position = 12001;
          container = profile.containers."Personal".id;
        };
      };
      # Work workspace
      "Gmail (Work)" = {
        url = "https://mail.google.com";
        position = 2000;
        isEssential = true;
        workspace = profile.spaces."Work".id;
        container = profile.containers."Work".id;
      };
      "Google Calendar (Work)" = {
        url = "https://calendar.google.com";
        position = 3000;
        isEssential = true;
        workspace = profile.spaces."Work".id;
        container = profile.containers."Work".id;
      };
      "JIRA" = {
        url = "https://webshopapps.atlassian.net/jira/software/c/projects/ENG26/boards/192?assignee=62b03e83566f3e7b0a8df8f8";
        position = 4000;
        workspace = profile.spaces."Work".id;
        container = profile.containers."Work".id;
      };
      "JIRA Dashboard" = {
        url = "https://webshopapps.atlassian.net/jira/dashboards/10340?assignee=62b03e83566f3e7b0a8df8f8";
        position = 5000;
        workspace = profile.spaces."Work".id;
        container = profile.containers."Work".id;
      };
      "Confluence" = {
        url = "https://webshopapps.atlassian.net/wiki/spaces/ShipperHQ1/overview";
        position = 6000;
        workspace = profile.spaces."Work".id;
        container = profile.containers."Work".id;
      };
      "GitLab" = {
        url = "https://gitlab.com/ShipperHQ";
        position = 7000;
        workspace = profile.spaces."Work".id;
        container = profile.containers."Work".id;
      };
      "Google Drive" = {
        url = "https://drive.google.com/drive/u/0/folders/1MUa6UZl7c-x0fRSpXJi_oQnJjvIZSNEm";
        position = 8000;
        workspace = profile.spaces."Work".id;
        container = profile.containers."Work".id;
      };
      "ClickUp" = {
        url = "https://app.clickup.com/90141311281/my-work/tasks";
        position = 8500;
        workspace = profile.spaces."Work".id;
        container = profile.containers."Work".id;
      };
    };

    # Icons: chrome://browser/skin/zen-icons/selectable/{name}.svg
    # Full list: unzip -l $(nix eval .#nixosConfigurations.demon.config.home-manager.users.addg.programs.zen-browser.package --raw)/lib/zen/browser/omni.ja | grep selectable
    spaces = {
      "Main" = {
        icon = "chrome://browser/skin/zen-icons/selectable/star.svg";
        position = 1000;
        container = profile.containers."Personal".id;
      };
      "Work" = {
        icon = "chrome://browser/skin/zen-icons/selectable/briefcase.svg";
        position = 2000;
        container = profile.containers."Work".id;
      };
    };
  };

  # 1Password claims Cmd+. (workspace forward) on macOS; back to Ctrl+. as on Linux. Extension "Ctrl" is Command here, "MacCtrl" is Control.
  home.activation.zenOnePasswordShortcut = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (lib.hm.dag.entryAfter ["writeBoundary"] (let
    profileDir = "${config.programs.zen-browser.profilesPath}/${config.programs.zen-browser.profiles.default.path}";
    settings = "${profileDir}/extension-settings.json";
  in ''
    (
      id=${lib.escapeShellArg pkgs.firefox-addons.onepassword-password-manager.addonId}
      if /usr/bin/pgrep -xq zen; then echo "zen: quit Zen and switch again, or it keeps 1Password on Cmd+." >&2; fi
      installDate=$(${lib.getExe pkgs.jq} --arg id "$id" '[.addons[]? | select(.id == $id) | .installDate][0] // 0' ${lib.escapeShellArg "${profileDir}/extensions.json"} 2>/dev/null || echo 0)
      current='{"version":3}'
      if [ -s ${lib.escapeShellArg settings} ]; then current=$(cat ${lib.escapeShellArg settings}); fi
      merged=$(${lib.getExe pkgs.jq} -c --arg id "$id" --argjson date "$installDate" '
        .commands._execute_browser_action.precedenceList =
          ([.commands._execute_browser_action.precedenceList[]? | select(.id != $id)]
           + [{id: $id, installDate: $date, value: {shortcut: "MacCtrl+Period"}, enabled: true}])
      ' <<<"$current") && [ -n "$merged" ] || { echo "zen: invalid JSON in ${settings}" >&2; exit 1; }
      if [ "$merged" != "$(${lib.getExe pkgs.jq} -c . <<<"$current")" ]; then
        tmp=$(mktemp)
        printf '%s\n' "$merged" >"$tmp"
        run install -Dm600 -T "$tmp" ${lib.escapeShellArg settings}
        rm -f "$tmp"
      fi
    )
  ''));
}
