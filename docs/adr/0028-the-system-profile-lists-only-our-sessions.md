---
status: accepted
date: 2026-11-28
---

# The system profile lists only our sessions, so greeters that scan it still reach the dispatcher

## Context and Problem Statement

ADR 0010 replaces upstream's session entries in `sessionData.desktops` and
assumed noctalia-greeter reads only that. It does not: its search order is
hardcoded as `/usr/local/share`, `/usr/share`, `/run/current-system/sw/share`,
then `XDG_DATA_DIRS`, keeping the first entry of each `Name=`. nixpkgs' uwsm
module adds `/share/wayland-sessions` to `environment.pathsToLink`, so the
system profile carries upstream's `hyprland.desktop` ("Hyprland") and
`hyprland-uwsm.desktop` ("Hyprland (uwsm-managed)"), neither wrapped in
`session-dispatcher`.

On freya the greeter listed both upstream entries, hid our wrapped "Hyprland"
behind upstream's, and remembered the unwrapped pick. Every desktop login
skipped the dispatcher, so the "Gaming Mode" launcher refused to switch.

## Considered Options

1. Replace the profile's `share/wayland-sessions` and `share/xsessions` with
   links to `sessionData.desktops` in `environment.extraSetup`.
2. Add our rendered entries to `environment.systemPackages` with `hiPrio`.
3. Patch noctalia-greeter to drop its `/run/current-system/sw/share` search.
4. Drop `/share/wayland-sessions` from `environment.pathsToLink`.

## Decision Outcome

Chosen: option 1. The profile and the display manager list the same
sessions, the ones registered in `services.displayManager.sessionPackages`,
with ours replacing upstream's by file name.

- Option 2 rejected: it shadows only the file names we render. Any other
  upstream entry in the profile ("Hyprland (uwsm-managed)" on a host whose
  entry is named differently, Plasma's X11 session) still shows.
- Option 3 rejected: scanning the system profile is the greeter's documented
  behaviour, so the patch is carried forever, and other tools reading the
  profile still see upstream's entries.
- Option 4 rejected: `pathsToLink` only appends, so removing an entry means
  `mkForce` over every module's list. uwsm also resolves `hyprland.desktop`
  through `XDG_DATA_DIRS`, which needs the profile to keep a session folder.

### Consequences

- Good: greeters list only our entries, wherever they look, and uwsm finds
  our `NoDisplay` `hyprland.desktop` under the name it asks for.
- Good: the profile's session list and the display manager's cannot drift.
- Bad: a session installed only through `systemPackages`, never registered
  in `sessionPackages`, disappears from every greeter. Register it instead.
- Neutral: a greeter's remembered pick of a dropped upstream entry
  ("Hyprland (uwsm-managed)") no longer resolves; pick "Hyprland" once.
