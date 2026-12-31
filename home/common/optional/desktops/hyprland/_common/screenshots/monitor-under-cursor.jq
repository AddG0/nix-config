# Picks the monitor under the cursor from hyprctl's batch reply (cursorpos, monitors), or the focused one if it is on none.

# Odd transforms rotate 90° or 270°, so the monitor's width and height swap.
def logical_size: .scale as $s | if .transform % 2 == 1 then [.height / $s, .width / $s] else [.width / $s, .height / $s] end;

.[0] as $c
| .[1] as $monitors
| ($monitors | map(select(logical_size as [$w, $h] | $c.x >= .x and $c.x < .x + $w and $c.y >= .y and $c.y < .y + $h))[0])
  // ($monitors[] | select(.focused))
