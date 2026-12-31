# A floating btop (system monitor) popup on Hyprland: a dedicated ghostty window opened and closed by one key.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.hyprland.btop;
  hypr = lib.custom.hyprland;

  # Own app-id so the window rule below can't catch a regular ghostty window.
  appId = "dev.addg.btop";

  toggle = pkgs.writeShellApplication {
    name = "hypr-btop-toggle";
    runtimeInputs = [pkgs.hyprland pkgs.jq pkgs.coreutils];
    text = ''
      appId=${lib.escapeShellArg appId}

      addr=$(
        hyprctl clients -j \
          | jq -r --arg c "$appId" 'first(.[] | select(.class == $c) | .address) // ""'
      )

      if [ -n "$addr" ]; then
        hyprctl dispatch "hl.dsp.window.close({ window = \"address:$addr\" })"
        exit 0
      fi

      # 80x24 is btop's floor; in cells it holds at any font size and gives the
      # clamp below its baseline. confirm-close-surface off: btop counts as a
      # running process, so closing the window would only pop a dialog.
      setsid ${lib.getExe pkgs.ghostty} \
        --class="$appId" \
        --title=btop \
        --confirm-close-surface=false \
        --window-width=80 \
        --window-height=24 \
        -e ${config.programs.btop.package}/bin/btop &

      # Ghostty commits its own cell-derived size just after map, clobbering a
      # `size` window rule — so sizing has to wait for the window. Hyprland
      # resizes around the center point, so `center` still holds afterwards.
      floor=""
      for _ in $(seq 1 60); do
        floor=$(
          hyprctl clients -j \
            | jq -r --arg c "$appId" \
                'first(.[] | select(.class == $c) | [.address, .size[0], .size[1], .monitor] | @tsv) // ""'
        )
        [ -n "$floor" ] && break
        sleep 0.05
      done

      if [ -z "$floor" ]; then
        echo "hypr-btop-toggle: no $appId window appeared within 3s" >&2
        exit 1
      fi
      IFS=$'\t' read -r addr minWidth minHeight monitor <<<"$floor"

      # A percentage of a small screen can land under btop's floor.
      size=$(
        hyprctl monitors -j \
          | jq -r --argjson id "$monitor" --argjson minWidth "$minWidth" --argjson minHeight "$minHeight" \
              '.[] | select(.id == $id) | . as $m
               | (if .transform % 2 == 1 then [.height, .width] else [.width, .height] end | map(. / $m.scale)) as [$width, $height]
               | [([$width * ${toString cfg.size.width} / 100, $minWidth] | max | floor), ([$height * ${toString cfg.size.height} / 100, $minHeight] | max | floor)]
               | "x = \(.[0]), y = \(.[1])"'
      )
      if [ -z "$size" ]; then
        echo "hypr-btop-toggle: no monitor $monitor to size $appId on" >&2
        exit 1
      fi
      hyprctl dispatch "hl.dsp.window.resize({ $size, window = \"address:$addr\" })"
    '';
  };
in {
  options.modules.hyprland.btop = {
    toggleKey = lib.mkOption {
      type = lib.types.str;
      default = "SUPER + SHIFT + t";
      example = "CTRL + SHIFT + escape";
      description = "Keys that toggle the floating btop, as Hyprland's hl.bind takes them.";
    };

    size = {
      width = lib.mkOption {
        type = lib.types.ints.between 1 100;
        default = 65;
        description = "Window width in percent of the monitor's, at least btop's 80 columns.";
      };
      height = lib.mkOption {
        type = lib.types.ints.between 1 100;
        default = 70;
        description = "Window height in percent of the monitor's, at least btop's 24 rows.";
      };
    };

    toggleCommand = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      description = ''
        Command that toggles the floating btop, for bar widgets that want to
        trigger the same action as `toggleKey`.
      '';
    };
  };

  config = {
    modules.hyprland.btop.toggleCommand = lib.getExe toggle;

    wayland.windowManager.hyprland.settings = {
      window_rule = [
        {
          match.class = "^(${lib.escapeRegex appId})$";
          float = true;
          center = true;
        }
      ];

      bind = [(hypr.bind cfg.toggleKey (hypr.exec cfg.toggleCommand))];
    };
  };
}
