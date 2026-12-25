# How game windows open on demon (Hyprland)

Recorded 2026-12-16 with a read-only listener: Hyprland's event socket
(`openwindow`, `closewindow`, `fullscreen`, `movewindow`) plus `hyprctl clients`
polled every 0.2 s for windows of class `steam_app_*` or `gamescope`. Monitors
at their declared layout (SteamVR running, its layout not applied). Times are
seconds after the game's first window.

## Goal

One policy, configured once, for every window tagged `game`: no game opening
tiny, tiled beside other windows, off-screen, or on the wrong monitor, and
splash screens left alone. Per-game rules only as exceptions.

Rejected before recording: gamescope around every game (Option A), since it is
buggy on some of these games; writing each game's own display config from Nix,
one format per game and rewritten on exit.

## Rocket League (252950), Proton

| t | Window | Notes |
|---|---|---|
| −20.6 s | `steam` "Rocket League", 1.4 s | Steam's launch dialog |
| −13.0 s | `zenity` "Rocket League", 9 s | our `requireController` prompt |
| −2.1 s | `zenity` "ProtonFixes", instant | Proton |
| 0 | `steam_app_252950` "Rocket League", 800×450, floating, 1.8 s, pid A | the pre-load window |
| +2.3 s | `steam_app_252950` "Rocket League (64-bit, DX11, Cooked)", tiled 1267×2102, pid B | the game, a new window and process |

`TASystemSettings.ini` then held `Borderless=True`, `Fullscreen=False`,
`ResX=1267`, `ResY=2102`: the game saves the tiled size as its resolution, so
each launch asks for the shape it was squeezed into last time.

## Scrap Mechanic (387990), Proton

| t | Window | Notes |
|---|---|---|
| −1.8 s | `zenity` "ProtonFixes", instant | Proton |
| 0 | `steam_app_387990` "Scrap Mechanic", tiled 1268×2102 | one window for loading and play; tiled only through our `float off` rule, as it maps as a small floating dialog |
| +14.5 s | same window, fullscreen 3840×2160 on DP-3 | the game asked for fullscreen itself |

## R.E.P.O. (3241660), Proton in gamescope (`games.nix`)

| t | Window | Notes |
|---|---|---|
| −11 s | `gamescope` "gamescope", fullscreen, 60 ms | gamescope starting |
| 0 | `gamescope` "REPO" → "R.E.P.O.", fullscreen 3840×2160 on DP-3 | the game inside gamescope's one window |

First launch: the workspace left fullscreen 11 s later and the window ended up
tiled 1268×2102; Hyprland's `fullscreen` event names no window, so whether the
user or the game caused it is unknown. Second launch stayed fullscreen with
focus elsewhere.

## What this means for a global policy

1. A splash is rare (Rocket League only) and easy to tell: a separate small
   floating window that closes before the game's window opens.
2. A size limit alone misreads Scrap Mechanic, whose only window is small and
   floating without our rule. "Small floating" can only mean "splash" while it
   closes within a few seconds.
3. The common failure is tiling: a game window, or gamescope's, tiled into the
   workspace beside other windows. Rocket League then persists that size.
4. Games that fullscreen themselves (Scrap Mechanic, R.E.P.O.) must not be
   fought: a window already fullscreen is left alone.
5. gamescope's window carries the `game` tag (checked live), so the policy covers it like any other game window.
6. Steam's launch dialog, our `zenity` prompts and ProtonFixes are not tagged
   `game`, so a policy on the `game` tag leaves them alone.

## Open

- Whether R.E.P.O.'s first drop out of fullscreen was the game.
- Target monitor: DP-3 or the focused one. Fullscreen, not maximised, was chosen.
- Other games in the library not yet recorded.

## Addendum: as built (2026-12-16)

`home/common/optional/gaming/game-fullscreen/`, imported by the gaming core,
holds everything: one policy, run on Hyprland, niri and Plasma.

- Hyprland and niri share `policy.sh`, behind a backend each
  (`hyprland.sh`, `niri.sh`) supplying `opened_id`, `window_state` and
  `fullscreen_on`, as user services fed each compositor's event stream.
- Plasma runs the same policy as a KWin script (`kwin/`), configured through
  kwinrc's `[Script-gamefullscreen]`.
- A game is a window whose class or app id matches `gaming.windowClasses`, the
  regexes Hyprland's `game` tag and the niri Safe Eyes guard already use.

Per window as it opens:

- Not a game: left alone.
- Floating and narrower than 60% of its monitor: may be a splash. If it closes
  within 3 s it is left alone; if it is still open, it is the game. On Plasma
  every window floats, so a game whose saved window is narrow (Rocket League's
  1267 px) goes fullscreen after the 3 s rather than at once.
- Already fullscreen: left alone. niri has no fullscreen flag and its action
  toggles, so there a window covering its whole output counts as fullscreen.
- Otherwise: on desktops, moved to the declared primary monitor
  (`display.monitors.*.primary`) if it opened elsewhere, then focused and
  fullscreened. On laptops (`hostType = "laptop"`) it is fullscreened where it
  opened, since their primary flag can only name the panel.

The module also carries Hyprland's `center` rule for floating game windows, so
a splash opens mid-monitor rather than at a stale position. Tests
(`game-fullscreen/tests/`) replay the recorded sequences on all three: the
policy against fake `hyprctl` and `niri`, and the KWin script in node against a
fake KWin.

## Addendum: ARK's splash (2026-12-21)

ARK: Survival Ascended (2399830) opens an untitled 1202×676 floating splash
that stays up 3.6–7.2 s, until its fullscreen game window maps. The 3 s wait
read it as the game: the policy tiled and fullscreened it, and the splash kept
drawing at its own size. The wait is now 10 s on every backend, so a game whose
only window is small and floating (Rocket League's 1267 px window on Plasma)
goes fullscreen after 10 s. On Hyprland and niri the wait now runs by the
clock: it counted 0.1 s sleeps, and each poll's `hyprctl` and `jq` stretched a
nominal 3 s to about 5 s.

## Addendum: launchers (2026-12-25)

Cyberpunk 2077's REDlauncher (`steam_app_1091500`, 1280×768, floating) stays open until
Play, so the wait read it as the game and fullscreened it after 10 s. On Hyprland and
niri a small floating game window is now always left alone, with no wait: game windows
open tiled there, and Scrap Mechanic, the one small floating game window recorded, is
tiled by its own `float off` rule. Plasma's KWin script keeps the wait, since every window
floats there and Rocket League's narrow game window would otherwise never fullscreen.
