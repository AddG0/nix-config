# Automatic monitor brightness on demon: wluma vs Clight

Question: can demon set monitor brightness from the room's light or the time of day, the way a
MacBook does, now that Noctalia drives hardware brightness over DDC/CI? demon has no ambient light
sensor; the only camera is an OBSBOT Tiny 2. Read from source: wluma 4.11.1 as packaged in
nixpkgs (`/nix/store/k2xzrvaj…-source`); Clight from its README and search results only.

## Findings

- **MacBooks use an ambient light sensor, not the camera.** Linux tools that lack one can treat a
  webcam frame's average lightness as a light reading.
- **The ASUS (DP-2) can't take part.** It advertises VCP 0x10 but rejects writes:
  `ddcutil --display 2 setvcp 10 40` returns `Verification failed for feature 10` and the value
  stays 80/80. The LG, Dell and EDGE accept writes.
- **wluma learns from manual changes.** It polls each display's brightness; any value it didn't set
  itself counts as a user preference (`src/brightness/controller.rs:58`, "check if user wants to
  learn a new value"). Changes made with Noctalia's slider or keys therefore train it. The default
  `adaptive` predictor fits those points against the light reading and screen content.
- **wluma's webcam mode opens the camera every 2 s.** `src/als/webcam.rs` reopens the V4L2 device
  and grabs one frame on each step, sleeping `WAITING_SLEEP_MS = 2000` between them. On the
  OBSBOT that means constant open/close cycles, which may wake its gimbal or light its indicator,
  and the open may fail while OBS or a call holds the camera.
- **wluma has a time-of-day mode.** `[als.time]` maps hours to named profiles
  (`thresholds`, `src/als/time.rs`), so the predictor learns a brightness per time band with no
  camera at all. That covers the old 9 pm–7 am dimming and learns its level.
- **Screen-content capture costs direct scanout.** wluma's default capturer uses Hyprland
  screencopy. demon's config already notes that any Hyprland screencopy blocks direct scanout
  (`home/primary/demon.nix`, gpu-screen-recorder block). `capturer = "none"` per output turns it
  off.
- **wluma polls DDC continuously.** Each `[[output.ddcutil]]` display is read every 500 ms
  (direct) or 800 ms (CLI fallback) (`src/brightness/ddcutil.rs:15-17`). Untested whether that
  traffic upsets the LG or Dell.
- **Packaging.** nixpkgs has wluma 4.11.1 and a home-manager `services.wluma` module (`enable`,
  `package`, `settings`, `systemd`). The upstream README on `main` documents newer options
  (`[als.time] levels`, `gamma`, `[idle]`) that 4.11.1 lacks; 4.11.1 uses `thresholds`.
- **Clight** captures from a webcam or ALS through the Clightd D-Bus service and drives external
  monitors through ddcutil. Its README doesn't mention learning from manual changes, and it also
  manages colour temperature, dimming and DPMS, which overlap wlsunset and hypridle. nixpkgs has
  Clight 4.11 and Clightd 5.9 with a NixOS `services.clight` module. Its capture interval wasn't
  checked.

## Judgement

wluma fits better: it learns the levels instead of needing them picked up front, and its time mode
needs no camera. Start with `[als.time]`, `capturer = "none"`, and the three DDC monitors that
accept writes (LG, Dell, EDGE), leaving Noctalia's own schedule off so the two don't fight. Try the
webcam source only if time bands prove too coarse, and test how the OBSBOT reacts first.

Open: whether 500 ms DDC polling causes flicker or OSD pop-ups on any panel, and whether the ASUS
accepts brightness with HDR off.

## Sources

- [wluma] https://github.com/max-baz/wluma
- [Clight] https://github.com/FedeDP/Clight
- [Clightd] https://github.com/FedeDP/Clightd
- [Linux Uprising] https://www.linuxuprising.com/2021/02/clight-uses-your-webcam-to-adjust.html
