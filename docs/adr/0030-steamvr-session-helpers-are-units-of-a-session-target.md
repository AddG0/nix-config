---
status: accepted
date: 2026-12-12
---

# SteamVR session helpers are units of a session target

## Context and Problem Statement

Some things must run exactly while SteamVR does: the VR monitor layout, which
frees a display head before vrcompositor leases the headset, and Baballonia
with the Beyond's eye cameras. The layout had its own watcher service. Baballonia
was started by a SteamVR dashboard-overlay entry whose launcher restarted the
`baballonia` user service and then had to stay running, because SteamVR
relaunches an auto-launched overlay that exits.

That launcher stayed running after SteamVR exited (`sleep infinity`). Steam
counts SteamVR as running until every process it started exits, so SteamVR
stayed "Running" in the library, STOP did nothing, and a Steam restart left the
old client running beside the new one (2026-12-11/12). Two watchers would also
have had to detect the same SteamVR start.

## Considered Options

1. A user target, `steamvr-session.target`, that one watcher starts when
   vrserver starts and stops once SteamVR has exited; helpers are plain units
   wanted by it and part of it.
2. Keep the overlay entry, with its launcher waiting on vrserver (`pidwait`)
   instead of sleeping.
3. Baballonia's own "start with SteamVR" setting.
4. Launch Baballonia itself as the overlay, with no service.

## Decision Outcome

Chosen: option 1 (`programs.steamvr.session`).

- The watcher detects SteamVR the way the layout watcher did: inotify on
  vrserver being opened, then `pidwait` on vrserver and vrcompositor. A
  restarted watcher joins a running session, and stops a target left active
  once SteamVR is gone.
- The monitor layout is a oneshot unit (`apply` on start, `restore` on stop)
  ordered before the target, plus a recover unit at login for a session that was
  cut short. `apply` does nothing once vrcompositor runs, since the head is then
  already leased.
- Baballonia waits for the gaze driver's UDP port, since its link breaks for good
  on a send nothing receives.
- WayVR stays an auto-launched overlay: it is one, and exits with SteamVR.
- SteamVR is the OpenXR runtime only during a session (added 2026-12-13):
  GE-Proton's OpenXR probe starts SteamVR for any game that finds a runtime
  (proton-ge-custom#942, still open as #1104), so Lethal Company opened it.
  Valve's Proton never starts SteamVR from OpenXR either, so a VR game launched
  with SteamVR closed loses nothing.
- Option 2 rejected: it works, but keeps a placeholder process whose only job is
  to satisfy SteamVR's relaunch, and ties Steam's idea of SteamVR running to it.
- Option 3 rejected: Baballonia registers its own manifest at its store path,
  which launches the raw binary without the wrapper it needs, and every update
  leaves a stale registration SteamVR prefers. It also cannot be ordered after
  the cameras.
- Option 4 rejected: the cameras would need starting some other way, and a
  crash would get SteamVR's relaunch loop instead of systemd's restart.

### Consequences

- Good: nothing SteamVR starts outlives it, so Steam sees SteamVR close.
- Good: one place knows when SteamVR runs; another session helper is a unit with
  `WantedBy`/`PartOf` on the target.
- Good: a watcher restart mid-session no longer touches the session's units.
- Bad: on a host with both Hyprland and niri, the other compositor's layout unit
  logs a failed dependency at each session start; it stays inactive.
