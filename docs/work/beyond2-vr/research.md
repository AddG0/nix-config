# Bigscreen Beyond 2 on demon: what's left to try

Searched on 2026-11-29 for anything new since the last check (2026-11-08). The full history of what failed on demon is in `hosts/common/optional/nixos/vr.nix` and the assistant's memory notes. In short: every runtime, compositor and driver from 580 to 620.73.04 fails the same way. Direct mode starts, but nvkms never delivers the flip event, and the render thread's watchdog aborts after about 5.5 s.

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
