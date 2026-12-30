# Prep scripts for Sunshine (game-streaming host) on Hyprland, run by its global_prep_cmd: virtual monitor and Noctalia notification redirection.
{
  config,
  lib,
  pkgs,
  ...
}: let
  monitorNames = map (m: m.output) config.display.monitors;
  primaryNames = map (m: m.output) (builtins.filter (m: m.primary) config.display.monitors);

  disableMonitors =
    lib.concatMapStringsSep "\n" (name: ''
      hyprctl keyword monitor "${name},disable"'')
    monitorNames;

  primaryMon = builtins.head primaryNames;

  # Parse workspace rules like "1, monitor:DP-3, default:true" → { ws, mon }
  wsRules = let
    rules = config.wayland.windowManager.hyprland.settings.workspace or [];
    parseRule = rule: let
      parts = lib.splitString "," rule;
      wsId = lib.trim (builtins.head parts);
      monPart = lib.findFirst (p: lib.hasPrefix "monitor:" (lib.trim p)) null (builtins.tail parts);
      mon =
        if monPart != null
        then lib.removePrefix "monitor:" (lib.trim monPart)
        else null;
    in
      if mon != null
      then {
        ws = wsId;
        inherit mon;
      }
      else null;
  in
    builtins.filter (x: x != null) (map parseRule rules);

  configuredWsIds = map (r: r.ws) wsRules;

  moveConfiguredWs =
    lib.concatMapStringsSep "\n" (r: ''
      hyprctl dispatch moveworkspacetomonitor ${r.ws} ${r.mon}'')
    wsRules;

  # Bash case pattern for configured workspace IDs (e.g. "1|2|3")
  configuredPattern = lib.concatStringsSep "|" configuredWsIds;

  # The zz- prefix is load-bearing: Noctalia merges *.toml alphabetically, so it must sort after config.toml.
  nocDropIn = "\${XDG_CONFIG_HOME:-$HOME/.config}/noctalia/zz-sunshine.toml";

  # Sunshine starts before Hyprland exports HYPRLAND_INSTANCE_SIGNATURE, so find the socket dir at run time.
  detectHyprSig = ''
    if [ -z "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
      HYPR_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr"
      shopt -s nullglob
      for d in "$HYPR_DIR"/*/; do
        if [ -S "''${d}.socket.sock" ]; then
          sig="''${d%/}"
          HYPRLAND_INSTANCE_SIGNATURE="''${sig##*/}"
          export HYPRLAND_INSTANCE_SIGNATURE
          break
        fi
      done
      if [ -z "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        echo "Error: no running Hyprland instance found in $HYPR_DIR" >&2
        exit 1
      fi
    fi
  '';

  sunshine-connect = pkgs.writeShellApplication {
    name = "sunshine-connect";
    runtimeInputs = [pkgs.hyprland pkgs.jq];
    text = ''
      ${detectHyprSig}

      # Create headless output
      hyprctl output create headless
      sleep 1

      HEADLESS=$(hyprctl -j monitors | jq -r '[.[] | select(.name | test("^HEADLESS-")).name] | first // empty')
      if [ -z "$HEADLESS" ]; then
        echo "Error: no headless monitor found" >&2
        exit 1
      fi

      FPS=''${SUNSHINE_CLIENT_FPS:-60}
      hyprctl keyword monitor "$HEADLESS,3840x2160@''${FPS},0x0,1"

      # Disable physical monitors
      ${disableMonitors}

      # Redirect Noctalia notifications to headless monitor
      NOC_DROP_IN="${nocDropIn}"
      mkdir -p "$(dirname "$NOC_DROP_IN")"
      printf '[notification]\nmonitors = ["%s"]\n' "$HEADLESS" > "$NOC_DROP_IN"

      echo "Sunshine session active on $HEADLESS"
    '';
  };

  sunshine-disconnect = pkgs.writeShellApplication {
    name = "sunshine-disconnect";
    runtimeInputs = [pkgs.hyprland pkgs.jq];
    text = ''
      ${detectHyprSig}

      # Reload drops the disable keywords and re-applies the declared monitorv2 rules.
      hyprctl reload
      sleep 2

      # Move configured workspaces back to their monitors
      ${moveConfiguredWs}

      # Move any remaining workspaces to primary monitor
      for ws in $(hyprctl -j workspaces | jq -r '.[].id'); do
      ${
        if configuredWsIds != []
        then ''          case "$ws" in
                    ${configuredPattern}) ;; # already moved
                    *) hyprctl dispatch moveworkspacetomonitor "$ws" "${primaryMon}" ;;
                  esac''
        else ''hyprctl dispatch moveworkspacetomonitor "$ws" "${primaryMon}"''
      }
      done

      # Restore Noctalia notifications to the monitors declared in config.toml
      rm -f "${nocDropIn}"

      # Remove headless outputs
      for HEAD in $(hyprctl -j monitors | jq -r '.[] | select(.name | test("^HEADLESS-")).name'); do
        hyprctl output remove "$HEAD"
      done

      echo "Physical monitors restored"
    '';
  };
in {
  xdg.configFile = {
    "sunshine/connect".source = "${sunshine-connect}/bin/sunshine-connect";
    "sunshine/disconnect".source = "${sunshine-disconnect}/bin/sunshine-disconnect";
  };

  home.packages = [sunshine-disconnect];

  # Monitor recovery is SUPERSHIFT+S in monitor-control.nix; Sunshine's disconnect hook still runs `sunshine-disconnect`.
}
