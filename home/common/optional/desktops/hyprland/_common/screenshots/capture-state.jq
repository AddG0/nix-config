# Turns hyprctl's batch reply (cursorpos, five getoptions, monitors) into the TSV row the screenshot script reads.

# getoption prints bare AARRGGBB, which keyword only parses with a 0x prefix.
def grad: .custom | split(" ") | map(if endswith("deg") then . else "0x" + . end) | join(" ");
def col: "0x" + (.custom | split(" ")[0]);
# Odd transforms rotate 90° or 270°, so the monitor's width and height swap.
def logical_size: .scale as $s | if .transform % 2 == 1 then [.height / $s, .width / $s] else [.width / $s, .height / $s] end;

.[0] as $c
| .[6] as $monitors
| (($monitors | map(select(logical_size as [$w, $h] | $c.x >= .x and $c.x < .x + $w and $c.y >= .y and $c.y < .y + $h))[0])
    // ($monitors[] | select(.focused))) as $m
| [(.[1] | grad), (.[2] | col), (.[3] | grad), (.[4] | col), .[5].int, ($m | tojson)] | @tsv
