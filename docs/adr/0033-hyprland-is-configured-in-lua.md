---
status: accepted
date: 2026-12-30
---

# Hyprland is configured in Lua

## Context and Problem Statement

Hyprland 0.55 added a Lua config beside hyprlang, its original format, and
Home Manager can write either. We pinned `configType = "hyprlang"`. Stylix then
dropped hyprlang: its Hyprland target writes Lua-shaped options under
`settings.config`, which hyprlang rejects, so every session opened with ten
config errors and six group colours were lost.

The two formats don't mix. Hyprland loads one of them, and under Lua
`hyprctl dispatch` takes a Lua expression and `hyprctl keyword` is refused, so
the scripts that drive Hyprland have to move with the config.

## Considered Options

1. Move the config, and every script that talks to Hyprland, to Lua.
2. Stay on hyprlang with Stylix's Hyprland target turned off, setting its
   colours ourselves.
3. Pin Stylix to the last commit that wrote hyprlang.
4. Keep hyprlang strings in our modules and translate them to Lua in one place.

## Decision Outcome

Chosen: option 1. Settings use Home Manager's Lua shape directly
(`settings.config`, `bind`, `window_rule`, `monitor`, …), with
`lib.custom.hyprland` building binds, dispatchers, environment and start
commands. Scripts send `hyprctl dispatch 'hl.dsp.…'` and
`hyprctl eval 'hl.…'`.

- Option 2 rejected: it copies Stylix's colour mapping here and leaves us on the
  format our dependencies are dropping.
- Option 3 rejected: the pin blocks every later Stylix fix and has to end in
  this same move.
- Option 4 rejected: it hides Hyprland's real option names behind a parser of
  our own, and the scripts would need the move anyway.

### Consequences

- Good: rules and binds are attribute sets, so modules read workspace pins as
  data instead of splitting strings.
- Good: `hl.monitor` merges into the monitor's live rule. SDR game mode sends
  only the colour change, so it no longer carries a copy of SteamVR's layout.
- Good: a misspelt option is an error instead of being ignored. The move found
  hy3 tab colours and percentage sizes that had silently stopped applying.
- Bad: hy3's functions exist only once the plugin has loaded, after the config's
  first pass, so its binds look them up on each keypress, and
  `Hyprland --verify-config` reports every `plugin.hy3` option as unknown.
- Bad: Hyprland picks the format at startup, so switching a running session
  between the two needs a new login.
