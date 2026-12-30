# `wlcrosshair-toggle-here`: show the crosshair on the focused monitor, or quit it.
# focusedOutput: command that prints the focused monitor's connector name; each compositor supplies its own.
{
  lib,
  pkgs,
  customPkgs,
  focusedOutput,
}: let
  # Cyan plus, outlined black to show on cyan scenes; even sizes centre it on a pixel boundary, #00E0E0 not #00FFFF avoids HDR colour fringing.
  # Draw it at the on-screen `size`: scaling is nearest-neighbour, so arms come out uneven otherwise.
  crosshair =
    pkgs.runCommand "crosshair.png" {
      nativeBuildInputs = [pkgs.imagemagick];
    } ''
      # PNG32: force RGBA + sRGB encoding. Without this, ImageMagick auto-
      # detects equal RGB channels and saves as grayscale, which Hyprland's
      # HDR pipeline appears to mis-convert into chromatically split colors.
      magick -size 64x64 xc:none \
        -fill '#000000' \
        -draw 'rectangle 28,14 35,27' \
        -draw 'rectangle 28,36 35,49' \
        -draw 'rectangle 14,28 27,35' \
        -draw 'rectangle 36,28 49,35' \
        -fill '#00E0E0' \
        -draw 'rectangle 30,16 33,25' \
        -draw 'rectangle 30,38 33,47' \
        -draw 'rectangle 16,30 25,33' \
        -draw 'rectangle 38,30 47,33' \
        -define png:color-type=6 PNG32:"$out"
    '';

  image = "${crosshair}";

  # Unchanged config quits the daemon; a changed one rewrites, reloads and forces visible.
  toggle = pkgs.writeShellApplication {
    name = "wlcrosshair-toggle-here";
    runtimeInputs = with pkgs; [customPkgs.wlcrosshair coreutils procps util-linux];
    text = ''
      config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}/wlcrosshair"
      config="$config_dir/config.toml"
      socket="/tmp/crosshair.sock"
      image=${lib.escapeShellArg image}
      size="''${WLCROSSHAIR_SIZE:-64}"

      mkdir -p "$config_dir"

      mon=$(${focusedOutput})
      if [ -z "$mon" ]; then
        echo "wlcrosshair-toggle-here: could not determine active monitor" >&2
        exit 1
      fi

      desired=$(printf 'path = "%s"\noutput = "%s"\nsize = %s\n' "$image" "$mon" "$size")
      current=""
      [ -f "$config" ] && current=$(cat "$config")

      changed=0
      if [ "$desired" != "$current" ]; then
        printf '%s' "$desired" > "$config"
        changed=1
      fi

      if pgrep -x wlcrosshair >/dev/null 2>&1; then
        if [ "$changed" = 1 ]; then
          # reload rebinds the surface and reloads the image; show overrides
          # preserved visibility. The daemon handles each IPC connection in
          # its own goroutine without locking, so reload and show can race
          # (show attaches NULL buffer while reload is tearing down) — sleep
          # long enough for reload's wayland roundtrips to complete.
          wlcrosshairctl reload
          sleep 0.2
          wlcrosshairctl show
        else
          # Quit rather than hide: a hidden layer surface still blocks direct scanout.
          pkill -x wlcrosshair || true
          while pgrep -x wlcrosshair >/dev/null 2>&1; do sleep 0.05; done
          rm -f "$socket"
        fi
      else
        setsid -f wlcrosshair >/dev/null 2>&1
        for _ in 1 2 3 4 5 6 7 8 9 10; do
          [ -S "$socket" ] && break
          sleep 0.05
        done
        if [ ! -S "$socket" ]; then
          echo "wlcrosshair-toggle-here: daemon failed to start" >&2
          exit 1
        fi
        wlcrosshairctl show
      fi
    '';
  };
in
  toggle
