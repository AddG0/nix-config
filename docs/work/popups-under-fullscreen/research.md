# Detecting a fullscreen video, and nothing else

Question: how can `popups-under-fullscreen` tell a fullscreen video apart from a
fullscreen game, a terminal, or a browser in F11?

## Signals Hyprland 0.56 exposes per window

Checked with `hyprctl -j clients` on demon, 2026-12-10.

| Field | Meaning | Why it isn't enough alone |
|---|---|---|
| `fullscreenClient` | the app asked for fullscreen | also F11 pages, games, slideshows |
| `contentType` | `wp_content_type_v1` hint (none/photo/video/game) | every window reads `none`; no sign Firefox implements it |
| `inhibitingIdle` | surface holds a `zwp_idle_inhibitor_v1` (or a rule) | Zen never creates one today (below); games via SDL do |
| `tags` | our `game` tag | only covers listed games |

Window rules can match `fullscreen_state_client` and `content`, but not playback
state ([Omarchy PR #12654](https://github.com/omacom/omarchy/pull/12654)).

## Firefox already separates video from audio

Firefox's `widget/gtk/WakeLockListener.cpp` (main):

- `audio-playing` is always a *background* lock; `video-playing` is foreground
  while the tab is visible, background otherwise.
- `WaylandIdleInhibit` refuses background locks, so audio never creates a Wayland
  inhibitor; a backgrounded video drops its lock (Bug 2057365).
- The inhibitor is created on the focused window's `wl_surface`, so it lands on
  the fullscreen video's toplevel.
- Other foreground topics: `screen` (page Screen Wake Lock API), `autoscroll`.

So with the Wayland backend, `inhibitingIdle` on a Firefox window means "visible
video playing" (or a page holding a screen wake lock).

## Why Zen doesn't do it today

Firefox picks the first available backend in order: FreeDesktopScreensaver,
Power, Portal, GNOME, XScreenSaver, WaylandIdleInhibit. On demon, hypridle owns
`org.freedesktop.ScreenSaver`, so Zen sends its lock over D-Bus to hypridle:
idle is held off, but no window carries the inhibitor.
`MOZ_WAKE_LOCK_TYPE=WaylandIdleInhibit` forces the Wayland backend for
foreground locks ([Omarchy PR #7877](https://github.com/omacom/omarchy/pull/7877),
[Mozilla bug 1877022](https://bugzilla.mozilla.org/show_bug.cgi?id=1877022)).
hypridle honours Wayland inhibitors by default, so idle behaviour is kept.

Known Firefox gap: playback that starts while the browser is unfocused does not
inhibit (bug 1877022).

## Decision: match the window to a playing MPRIS player

```
fullscreenClient != 0 and the window's PID owns an MPRIS player whose PlaybackStatus is Playing
```

Zen's `org.mpris.MediaPlayer2.firefox.instance_*` is owned by the same PID as
its windows (`busctl --user list`), so the lookup needs no change to Zen.

- playing fullscreen video: yes
- paused video, F11 page, keybind fullscreen, games, Spotify playing: no
- false positive left: an app-fullscreened page while another tab of the same
  Zen plays audio
- the D-Bus lookup runs only when a popup opens over an app's own fullscreen

Rejected: `fullscreenClient != 0 and inhibitingIdle`. It needs
`MOZ_WAKE_LOCK_TYPE=WaylandIdleInhibit` for Zen, which changes how Zen holds
off idle (and adds bug 1877022's unfocused-start gap); we keep Zen's wake-lock
behaviour unchanged.

## Not covered: VLC

Left out for now. VLC 3.0.24 publishes `org.mpris.MediaPlayer2.vlc`, so the
PID match may already cover it; not tested.

## Unverified

- Zen 1.24.3b's Firefox base includes the background-video exception.

## Verified on demon, 2026-12-10

Zen restarted with the variable: playing fullscreen YouTube read
`fullscreen 2, fullscreenClient 2, inhibitingIdle true`; after YouTube left
fullscreen it read `fullscreen 1, fullscreenClient 0, inhibitingIdle true`.
Before the variable, the same tab read `inhibitingIdle false`.
The listener's MPRIS lookup against the live bus: paused Zen → not playing,
playing Spotify → playing.

## Sources

- [Firefox WakeLockListener.cpp](https://github.com/mozilla-firefox/firefox/blob/main/widget/gtk/WakeLockListener.cpp)
- [Mozilla bug 1877022](https://bugzilla.mozilla.org/show_bug.cgi?id=1877022)
- [Omarchy PR #7877](https://github.com/omacom/omarchy/pull/7877), [#12654](https://github.com/omacom/omarchy/pull/12654)
- [awtarchy #380](https://github.com/dillacorn/awtarchy/issues/380)
- [content-type-v1](https://wayland.app/protocols/content-type-v1)
- [Hyprland 0.56 window rules](https://wiki.hypr.land/0.56.0/configuring/basics/window-rules/)
