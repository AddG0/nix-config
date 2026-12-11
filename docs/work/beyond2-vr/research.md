# Bigscreen Beyond 2 on demon: what's left to try

Searched on 2026-11-29 for anything new since the last check (2026-11-08). The full history of what failed on demon is in `hosts/common/optional/nixos/vr/core.nix` (then `vr.nix`) and the assistant's memory notes. In short: every runtime, compositor and driver from 580 to 620.73.04 fails the same way. Direct mode starts, but nvkms never delivers the flip event, and the render thread's watchdog aborts after about 5.5 s.

## Facts gathered

| Source | What it shows |
| --- | --- |
| NVIDIA 620.70.06 and 620.73.04 changelogs | Neither mentions direct mode, DRM leasing or page flips. 620.73.04's whole changelog is "Minor bug fixes and improvements". |
| demon, 2026-11-27 SteamVR run on 620.73.04 | Fails the same way: two `vkWaitForPresent` timeouts, then the watchdog fires at 5.564 s. Async rendering was already off (`Async support disabled`). |
| SteamVR-for-Linux #998 | The same abort with a Valve Index on an RTX 3050 (595/610). Open, no response from Valve. |
| SteamVR-for-Linux #1040 | The same abort with a PSVR2 on an RTX 4070 Laptop (615.78). Turning async off made it survivable there, but demon already runs with async off. |
| SteamVRLinuxFixes PR #3 (OMGrant) | A PSVR2 reaches direct mode on an **RTX 5090**, 610.57.04, KDE Wayland, SteamVR 2.17.10. So Blackwell plus a leased direct-mode display can work. |
| open-gpu-kernel-modules #1039 | scaronni's DSC RC-table patch (VESA DSC 1.1 Table E-5 values, plus the Beyond's entry in the DP WAR database) is rebased for 620. Naraenda reports a BSB2e "works perfectly" on 615.78.08 with it. |
| Naraenda/nix-config `modules/3_vr.nix` | Their working setup: KDE Plasma, Monado from `nixpkgs-xr` (git main), `XRT_COMPOSITOR_DESIRED_MODE=0` (72 Hz), `XRT_COMPOSITOR_COMPUTE=1`, `XRT_COMPOSITOR_USE_PRESENT_WAIT=1`, `U_PACING_COMP_TIME_FRACTION_PERCENT=90`, `STEAMVR_LH_ENABLE=1`, and `nvidia-modeset.conceal_vrr_caps=1`. Their GPU is not stated anywhere public. |
| SteamVR-for-Linux #917 | BSB2e users run 75 Hz, a mode set from the Bigscreen utility on Windows. SteamVR assumes 90 Hz. |
| `nixpkgs-xr#monado` | Monado git main at `55a136fc`. demon's nixpkgs still ships 25.1.0, which crashes in `steamvr_lh`. |

## Judgement

- **The DSC patch is unlikely to help.** scaronni's v2 changes the same RC parameters and the same WAR entry as the triple-groove patch already tested on demon. That patch was confirmed loaded and matching the headset's EDID. The fix targets block artifacts in an image that already displays, and demon's headset never displays at all.
- **Refresh rate is the one axis never tested.** Every run on demon used the EDID's preferred 90 Hz mode. Naraenda's working Monado picks mode 0, which is 72 Hz on the Beyond. A lower mode means a different DSC and link setup.
- **Naraenda's exact Monado setup has not been run on demon either.** The earlier Monado direct-mode runs used 595 with Monado 25.1.0, and later 610 with Monado main `a6d31c6c` and `COMPUTE=0`. Neither used 72 Hz or the 620 driver.
- **KWin is the only lease implementation not tried.** Hyprland, sway and Xorg all failed the same way, so it is a low-odds test.

## Sources

- [GamingOnLinux: 620.73.04](https://www.gamingonlinux.com/2026/11/nvidia-release-linux-driver-620-73-04-with-more-ambiguous-changes/)
- [GamingOnLinux: 620.70.06](https://www.gamingonlinux.com/2026/11/nvidia-stable-driver-620-70-06-released-for-linux/)
- [SteamVR-for-Linux #998](https://github.com/ValveSoftware/SteamVR-for-Linux/issues/998)
- [SteamVR-for-Linux #1040](https://github.com/ValveSoftware/SteamVR-for-Linux/issues/1040)
- [SteamVR-for-Linux #917](https://github.com/ValveSoftware/SteamVR-for-Linux/issues/917)
- [SteamVR-for-Linux #926](https://github.com/ValveSoftware/SteamVR-for-Linux/issues/926)
- [SteamVRLinuxFixes PR #3](https://github.com/BnuuySolutions/SteamVRLinuxFixes/pull/3)
- [open-gpu-kernel-modules #1039](https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1039)
- [scaronni's negativo17 branch](https://github.com/scaronni/open-gpu-kernel-modules/commits/negativo17/)
- [Naraenda/nix-config modules/3_vr.nix](https://github.com/Naraenda/nix-config/blob/develop/modules/3_vr.nix)
- [NVIDIA forum thread 294108](https://forums.developer.nvidia.com/t/bigscreen-beyond-hmd-unable-to-be-initialized-on-nvidia-possibly-due-to-dsc-bpp-issue/294108)

## Addendum, 2026-11-29: switching the headset to 75 Hz from Linux

| Check | Result |
| --- | --- |
| demon's EDID | Only `3840x1920@90` (plus a 640x480 fallback). A 2e that has been switched exposes `5088x2544@75` as well (KerseyFabrications capture). |
| Bigscreen Utility under Proton | Clicking 75 Hz only saves `"refresh_rate": "75hz"` to `beyond_settings.json`; the EDID stays unchanged. `utility.log` repeats `Fetching lighthouse serial.` → `Target device VID_35BD&PID_0101 parent was not found.` every 5 s. The Utility finds the tracking board by walking up the USB tree from the Beyond, and Wine's device tree has no USB parents. |
| `lighthouse_console downloadconfig` (native Linux, read-only) | The tracking board is `LHR-8348EF53` (`28de:2300`). Its config has no refresh or mode field; `seconds_from_photons_to_vblank` is 1/72. So the mode is not stored there. |
| Public HID protocol (beyond_squared, KerseyFabrications `beyond_ctl`) | Only `0x4C` LED, `0x46` fan, `0x49` brightness. No mode command has been published. |

What's left: a Windows VM with the headset's USB devices passed through (the Utility would then see a USB parent), a native Windows boot, or reverse-engineering the Utility's mode command, which means sending unknown feature reports to the headset.

- [KerseyFabrications/bigscreen-beyond-linux](https://github.com/KerseyFabrications/bigscreen-beyond-linux)
- [Linux VR Adventures: Bigscreen Beyond](https://vronlinux.org/docs/hardware/bigscreen-beyond/)

## Addendum, 2026-11-29: 75 Hz tested, refresh rate ruled out

The headset was switched to its 75 Hz mode from a Windows VM (quickemu, with the Beyond `35bd:0101` and the Tundra tracker `28de:2300` passed through on the xHCI bus). There, the Utility finds the lighthouse serial. It needed the VC++ runtime and Mesa's `opengl32.dll` with `GALLIUM_DRIVER=softpipe`, because llvmpipe exits the process on its first `SwapBuffers`. The EDID now lists `5088x2544@75` (preferred) and `3840x1920@90`.

| Runtime | Mode | Result |
| --- | --- | --- |
| Monado `55a136fc` (nixpkgs-xr), Hyprland lease, Naraenda's settings | 5088x2544@75 (mode 0) | Lease granted, session FOCUSED, then `vk_swapchain_present: VK_ERROR_UNKNOWN` + `vblank_event_func vkWaitForFences: VK_TIMEOUT` |
| SteamVR | 3840x1920@90 (picked "desired rate of 90 Hz" despite 75 being preferred) | Same `vkWaitForPresent` timeouts, watchdog at 5.714 s |

Refresh rate is not the variable: frames never present at 75 Hz either, on 620.73.04. Naraenda's working setup must differ in something not visible in their config, most likely the GPU generation.

## Addendum, 2026-11-29: present modes, and one untested lead

- Monado with `XRT_COMPOSITOR_PRESENT_MODE=immediate` fails the same way (`VK_ERROR_UNKNOWN` plus the vblank `VK_TIMEOUT`). The display surface doesn't support `mailbox`.
- Untested: display-head exhaustion. The only Linux success, `modetest` from a bare TTY, had every other monitor off, and every failure ran with three 4K monitors at 120, 144 and 240 Hz. `drm_info` shows 4 CRTCs with 3 in use and 1 free for the headset, so nothing is visibly short at the DRM level. Windows drives the headset with all monitors on, so this is unlikely. To test it, disable DP-2 and DP-3 and run Monado at 75 Hz.

## Addendum, 2026-12-06: NVIDIA forum thread 294108, read in full

All 69 posts (through #70, 2026-07-17), read through the forum's JSON API. No post reports a 50-series card, and no post describes our failure (direct mode enabled, then no frame ever presented).

| Post | Who, setup | Result |
| --- | --- | --- |
| #46, #55 | `aritger` (NVIDIA) | DSC pass-through EDID bit mishandled; fixed in 580 (bug 4834531). |
| #56 | `aritger` | "We haven't looked at the DRM lease issue, yet": the lease **latency** issue from #48, not a black headset. |
| #60, #63 | `paul337`, RTX 3080, 580.82.09, KDE Wayland | Works with SteamVR; tearing fixed by `nvidia-modeset.conceal_vrr_caps=1`. |
| #66, #67 | RTX 3090, 590.48.01, BSB2e | Works, apart from DSC "rainbow static". |
| #68, #69 | `babblebones`, `aritger` | triple-groove DSC patch for the static; NVIDIA "will investigate". |
| #62, #64 | RTX 3080 Ti laptop via USB-C→DP dongle | Right eye white, nothing else; unresolved. |
| #70 | Jetson Orin NX, L4T 540 | Panel flashes, headset resets; Tegra BSP lacks the 580 fix. |

Everything actionable in the thread is already tested on demon: drivers 580 and up, `conceal_vrr_caps=1`, the triple-groove patch, and VRR off on the other monitors. Every Linux success there is on Ampere (RTX 30-series).

- [Thread 294108](https://forums.developer.nvidia.com/t/bigscreen-beyond-hmd-unable-to-be-initialized-on-nvidia-possibly-due-to-dsc-bpp-issue/294108)

## Addendum, 2026-12-06: reports from Blackwell cards, and a monitor-count lead

None of these reports is a Beyond on a Blackwell card under Linux. The one that matches our failure is on Ampere, with a fix that points at the number of monitors.

| Source | Setup | Relevance |
| --- | --- | --- |
| rift-s-linux #33 | RTX 3060 Ti, **620.73.04**, KDE; card driving 4K 240 Hz + 4K 60 Hz + Rift S | **Same failure**: `Direct mode: enabled`, `vkWaitForPresent` timeout, watchdog at ~5.6 s, and nvidia-drm `Flip event timeout on head 0/1`. **Fixed by disabling the 4K 60 Hz monitor.** The reporter suspects display-head exhaustion (4K240 with DSC can take two heads); the maintainer added "Flip event timeout … can mean the card has no free display head" to its README. |
| Linus Tech Tips thread 1602178 (from the search summary; the page returned 403) | RTX 5090, Windows, Bigscreen Beyond | Display problems after an upgrade from a 3080 Ti; Bigscreen support said to wait for an NVIDIA patch, and the workaround was unplugging every monitor except the headset. |
| SteamVR-for-Linux #866 | Beyond 2e, RTX 4070 SUPER | Tearing fixed by disabling every monitor but one. |
| NVIDIA forum 341244 | RTX 5070 Ti, Valve Index, 580 | The only Blackwell VR report found. A different error: `vkAcquireXlibDisplayEXT: VK_ERROR_UNKNOWN`, so acquire fails. No NVIDIA reply. |

demon's kernel log (boot of 2026-11-27): `Flip event timeout` on heads 0/1/2 at desktop start (12:10, plus a `WARNING` in `__nv_drm_handle_flip_event`), and on heads 0/2 roughly every evening, but **none at the VR runs** (11-27 12:14, 11-29 15:52 and 15:54). SteamVR and Monado present through Vulkan direct mode, which bypasses nvidia-drm's atomic path, so the log can neither confirm nor rule out head exhaustion during VR. demon drives 4K 240 + 4K 144 + 4K 120, a heavier load than the rift-s-linux machine.

- https://github.com/lbgos/rift-s-linux/issues/33
- https://linustechtips.com/topic/1602178-pcvr-user-has-display-difficulties-with-rtx-5090/
- https://github.com/ValveSoftware/SteamVR-for-Linux/issues/866
- https://forums.developer.nvidia.com/t/nvidia-proprietary-non-open-modules-completely-unable-to-acquire-a-drm-lease-on-any-display-server-all-known-nvidia-drivers-any-hardware/341244

## Addendum, 2026-12-08: it works with fewer monitors — head exhaustion confirmed

With DP-2 (4K 144) and HDMI-A-1 (4K 120) disabled and DP-3 (4K 240) left on, `drm_info` showed one active CRTC. Then:

- Monado `55a136fc`, mode 0 (5088x2544@75), Hyprland lease: no `VK_ERROR_UNKNOWN` and no vblank `VK_TIMEOUT`; xrgears reached FOCUSED.
- SteamVR (3840x1920@90): `Startup Complete`, no `WaitForPendingPresent` errors, no watchdog abort in 40 s.
- The image was visible in the headset.

This supersedes every earlier conclusion that blamed driver versions, DSC or the lease path. Those tests all ran with three 4K high-refresh monitors on, which leaves the 5090 short of display heads for the headset (rift-s-linux #33 is the same failure with the same fix). Windows evidently allocates heads differently.

### Which monitor setups work (SteamVR, 2026-12-08)

| DP-3 (middle) | DP-2 (left) | HDMI-A-1 (right) | Headset |
| --- | --- | --- | --- |
| 240 | 144 | 120 | fails (control) |
| 240 | 120 | 120 | fails |
| 240 | 60 | 120 | fails |
| 240 | off | 120 | works |
| 240 | 144 | off | works |
| 240 | off | off | works |
| **144** | 144 | 120 | **works** |

DP-3's 4K 240 Hz mode is the one that takes two display heads. The refresh rates of DP-2 and HDMI-A-1 don't matter; only switching one of them off, or dropping DP-3 to 144 Hz, frees a head for the headset.

## Addendum, 2026-12-08: the Steam client crashes when it streams the desktop into VR

The Steam client segfaults in `steamui.so` (`+0x23b6fbd`, the same offset every time) about 1 s after logging `>>> Starting desktop stream`, which happens when the SteamVR dashboard shows a desktop view. It is not a capture failure:

| Steam setup | Capture result | Crash |
| --- | --- | --- |
| default | `Desktop capture unavailable, try running Steam with -pipewire` | yes |
| `-pipewire` | `Couldn't create GBM device` (pressure-vessel imports no GBM backends) | yes |
| `-pipewire` + `GBM_BACKENDS_PATH=/run/opengl-driver/lib/gbm` | portal session failed (no source picked) | yes |
| same, DP-3 picked in the share picker | **works**: `Start signal received`, stream connecting → paused | **yes** |

This is a known, unfixed Valve bug, reported for Steam Frame streaming with the same "1 s after Starting desktop stream" signature. The workaround is to avoid the dashboard's Desktop tab and use WayVR for desktop access in VR.

- https://github.com/ValveSoftware/steam-for-linux/issues/13699
- https://github.com/ValveSoftware/SteamVR-for-Linux/issues/963
- https://github.com/ValveSoftware/SteamVR-for-Linux/issues/915
- https://github.com/ValveSoftware/steam-runtime/issues/797 (the GBM import)

## Addendum, 2026-12-08: WayVR, parked

- WayVR (nixpkgs `wayvr` 26.8.0) has to run as `steam-run wayvr --openvr`. Run directly, OpenVR init fails (`Context init failed`), because SteamVR's `vrclient.so` needs the Steam runtime's libraries.
- It connects and shows its dashboard, then SteamVR 2.19.6's `vrcompositor` segfaults in `RenderThread` at `+0x4317e5`. This is SteamVR-for-Linux #1078, a use-after-free in `CVulkanVRRenderer::DestroyTexture` present in SteamVR 2.19.3 and later.
- Workarounds from the issue: SteamVR's `previous` branch (2.18.4), or a 1-byte patch to `vrcompositor` 2.19.6 (`0x4428be`: `0x81` → `0x76`), which updates overwrite.

- https://github.com/ValveSoftware/SteamVR-for-Linux/issues/1078

## Addendum, 2026-12-10: 90 Hz from Linux, and block artifacts

- The headset is back in its 90 Hz mode, switched from Linux with the sequence in `refresh-rate-switch-re.md`. The display only came back after pulling the link box's power; replugging the headset cable left DP-1 disconnected.
- In use, blocks of the image occasionally drop out. That matches the DSC rate-control artifacts in open-gpu-kernel-modules #1039. The open module now carries scaronni's two patches (Beyond DP WAR entry plus VESA DSC 1.1 RC parameters, negativo17 branch) through `overlays/flake-update-workarounds/nvidia-open-beyond-dsc.nix`; they apply cleanly to 620.73.04. Untested on demon at the time of writing.
- The earlier "don't re-attempt the DSC patch" verdict was about the black headset, which was head exhaustion; it says nothing about artifacts.

## Addendum, 2026-12-10: eye-tracking cameras at 90 fps from Linux

- The Bigeye cameras (`35bd:0202`, firmware `bcdDevice 0054`) still fail through V4L2: `ffmpeg` stops at `VIDIOC_REQBUFS: Invalid argument`, the v54 bug. The fixed 0.5.5 firmware flashes only from Windows.
- go-bsb-cams reads them over libusb and serves both eyes side by side (800x400 MJPEG, 400x400 each, infrared) at `localhost:8080/stream`. Pupils and glints are clearly visible.
- Upstream go-bsb-cams (`d0df45d`) delivered about 9 fps. Two causes, both patched in `scratch/go-bsb-cams` (commits `feafe22`, `c7ef548`):
  - Its MJPEG library sleeps `FrameInterval` (50 ms) per client frame and drops frames that arrive meanwhile. Setting it to 0 lifted the stream to about 72 fps.
  - go-uvc fails the whole read on any isochronous packet whose status is not `COMPLETED` (`libusb_iso_transfer failed: 1`, about one a second), and go-bsb-cams then reopens the camera. Skipping the packet instead, as the kernel and libuvc do, gives a steady 90.0 fps read with 2-3 undecodable frames a second, and 87.8 fps at the client.
- It still needs root: the Bigeye's USB node is `root:root 0664` with no uaccess ACL.

- https://github.com/LilliaElaine/go-bsb-cams
- https://github.com/kevmo314/go-uvc
- https://github.com/Project-Babble/Baballonia/issues/214

## Addendum, 2026-12-11: desktop text in WayVR, and scaling the desktop only while SteamVR runs

- WayVR's monitor text is limited by angular size, not render resolution. Measured: DP-2 is a 1.5 m wide overlay 1.6 m away (about 50°) showing 3840 px at Hyprland scale 1, about 77 desktop px per degree, against the Beyond 2e's roughly 25–32. SteamVR's supersampling (raised to 200%) doesn't apply to overlays; vrcompositor logs `Clamping render target scale to 1.5x total area` for its own target.
- Scaling the desktop to 2 while SteamVR runs would fit the existing `steamvr-refresh-rates` watcher, which already reloads Hyprland with a VR monitor fragment. A Hyprland reload applies a scale change without a relog. Not built; open on how running apps cope:
  - Native Wayland clients re-render for a new output scale; already running XWayland and GDK-scaled apps keep their old scale ([omarchy fix guide]). On demon the X11 clients were Steam and AWS VPN Client; with `force_zero_scaling` off they'd be stretched (blurry), not stuck.
  - Electron (ClickUp, Discord, Slack, Spotify, T3 Code here, all on Wayland) has open scale-change bugs: windows not resized after a scale-factor change when several frameless windows are open ([electron#36791], Windows and Ubuntu), and scale not following the monitor a window is on ([electron#35325]). Hyprland has had Chromium windows go blurry after any reload on a non-scaled monitor ([hyprland#8654], 0.45 era).
  - Integer scales avoid the fractional-scale bugs (layout not reflowing at 1.25: [hyprland#16164]).
  - Tested on demon 2026-12-11 with `hyprctl keyword monitor` (DP-2 and DP-3 to 2, DP-3 and HDMI-A-1 moved left), then `hyprctl reload`: the open Wayland and Electron apps looked right at 2 and after going back. Built as `vrScale` on the monitor options, applied by the same watcher.

- [omarchy fix guide] https://omarchylinux.org/fix/fractional-scaling-blurry-or-huge-apps/
- [electron#36791] https://github.com/electron/electron/issues/36791
- [electron#35325] https://github.com/electron/electron/issues/35325
- [hyprland#8654] https://github.com/hyprwm/Hyprland/issues/8654
- [hyprland#16164] https://github.com/hyprwm/Hyprland/issues/16164
