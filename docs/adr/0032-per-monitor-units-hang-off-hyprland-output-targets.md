---
status: accepted
date: 2026-12-17
---

# Per-monitor units hang off Hyprland output targets

## Context and Problem Statement

Noctalia's night light warms every monitor with one gamma ramp, and has no way to
leave a monitor out. On demon the ramp lands on the PQ signal of the HDR
monitors, so the middle one lost nearly all its blue. Two things were wanted on
top of a night light that covers every monitor: turning it off by hand on one
monitor, and turning it off on whichever monitor shows a game.

wlsunset can restrict itself to named outputs (`-o`), but only when it starts,
and only by connector name or exact description. Hyprland already had several
watchers each parsing its event socket for games (`sdr-game-mode`,
`game-fullscreen`, the Safe Eyes guard).

## Considered Options

1. One Hyprland watcher keeps `output@<monitor>.target` active for each monitor
   it shows and `game-on-output@<monitor>.target` while a `game` window is on
   that monitor's visible workspace. The night light is `wlsunset@<monitor>`,
   wanted by and part of the output target. A oneshot wanted by the game target
   stops it and starts it again afterwards.
2. A runner that keeps one wlsunset and restarts it with `-o` for every monitor
   not showing a game, plus a skip file for monitors turned off by hand.
3. `wlsunset@<monitor>` instances for each monitor in `display.monitors`, known
   at build time.
4. A noctalia overlay that skips listed outputs.

## Decision Outcome

Chosen: option 1, following ADR 0030's pattern of a watcher, a target, and
plain units.

- The watcher reconciles against the targets systemd actually has active, so a
  restarted watcher joins the running state and stops stale targets.
- To turn one monitor off by hand, run `systemctl --user stop wlsunset@<monitor>`.
  The game pause restores the night light only if it was running when the game
  arrived, and not when the game left because its monitor or the session is
  going away.
- niri keeps Home Manager's single all-monitor `wlsunset.service`. Nothing
  publishes output targets there.
- wlsunset reads the UTC offset once at start, so it restarts on the
  `tz-changed` marker that automatic-timezoned touches, as noctalia does.
- Option 2 rejected: it builds a second supervisor inside one unit, and killing
  a wlsunset it had just forked raced the fork and could hang. Each extra rule
  would have grown that script.
- Option 3 rejected: zephy names its panels by `desc:` prefix, which wlsunset
  can't match, and a monitor plugged in later would get no night light.
- Option 4 rejected: it gives a per-monitor night light but nothing to pause on
  games, and it is a patch to carry through every noctalia update.

### Consequences

- Good: each monitor's night light is its own unit, so stopping one never
  touches another, and nothing restarts wlsunset by hand.
- Good: anything else that should run per monitor, or while a game shows on one,
  becomes a unit with `Wants` on the template target. `sdr-game-mode` could move
  onto `game-on-output@` the same way.
- Bad: the night light now runs on a fixed 18:00–06:30 schedule instead of
  noctalia's location-based sun times, and loses noctalia's control-center
  toggle.
- Bad: under niri the night light can't be turned off per monitor or for games.
