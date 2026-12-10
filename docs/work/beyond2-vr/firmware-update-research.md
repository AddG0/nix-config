# Bigscreen Beyond 2e firmware updates from Linux

Research done on 2026-12-10. Nothing here touched the headset, Steam or the VM. The installed Utility's files were only read from disk.

## Recommended procedure (judgement)

Headset (mainboard) firmware: use the Utility under Proton on the host, which is the path the LVRA wiki reports as working. Bigeye camera firmware: use Windows only.

1. Before flashing, copy the Utility's `bin/` folder somewhere safe. It holds the only copies of `latest.beyondfw`, `eyetracking_firm.dfu`, `lighthouse_config_backup_LHR-*` and `headset_memory_backup_*`. Bigscreen says that if these are lost they cannot be recovered.
2. Release the headset from the VM so the host owns `0101`, `4004` and `1001`. A firmware update moves the device to `4004`, and whichever side owns the USB port at that moment must also own the new ID.
3. Add hidraw access for `1001` (error mode) and `0282` (Bigeye DFU). The rules already on the host (`60-steam-vr.rules` from steam-hardware, plus `vr.nix`) cover only `0101`, `0202`, `0105` and `4004`.
4. Set the Utility's launch options to `PROTON_ENABLE_HIDRAW=0x35BD/0x0101,0x35BD/0x4004,0x35BD/0x1001,0x35BD/0x0202,0x35BD/0x0282 %command%`. Use Proton Experimental or Proton 10 or newer.
5. Plug the link box straight into a motherboard port and close SteamVR. Run the update from the Utility's "Firmware Update Ready" prompt, or from Advanced settings (click the version number at the bottom of the window) → "Flash Beyond Firmware". Don't unplug or power off anything until it reports "Firmware update complete!".
6. Leave the Bigeye firmware (v54) alone unless you need the cameras to work as UVC devices on Linux. If you do, flash `eyetracking_firm_0.5.5.dfu` from a real Windows install or the VM. Under Proton the Utility cannot reach the camera's DFU device (see Q4).

Risk: low to moderate for the headset firmware, and moderate for the camera firmware. See "Risk assessment".

## Q1. Bigscreen's official update procedure

Facts:
- The Utility (Steam app 2467050) installs with SteamVR and runs from the system tray. The setup guide says firmware status is shown in the Utility, and you start an update by clicking the "Firmware Update Ready" notification. It warns: do not power off or disconnect the headset, or touch or shut down the PC, during the update. [mybeyond]
- Advanced settings (click the Utility version number) has these flash buttons: Flash Beyond Firmware, Flash Eyetracking Firmware, Flash Lighthouse Configuration and Flash Headset Memory Configuration. "Flash Beyond Firmware" is for when "the firmware update fails". The backups live in the Utility folder. [kb-utility]
- The KB names only one SteamVR dependency: a valid SteamVR (lighthouse) folder, which the 75/90 Hz switch needs. It says nothing about firmware needing internet or SteamVR running. [kb-utility]
- Strings in the installed `BeyondHID.exe` (0.108.2) show the Utility reads the lighthouse serial through SteamVR's lighthouse console tool: "Could not find the lighthouse console tool. Please set a valid SteamVR folder." [local binary]
- The installed `latest.beyondfw` (73,230 bytes) begins with the version string `0.4.4`. The update file ships with the Utility rather than being downloaded. [local file]
- No Discord or Reddit announcement of the procedure was found indexed.

Unknown: whether the "Beyond firmware:" field depends on SteamVR, the network or the lighthouse serial. No source says.

## Q2. USB IDs, bootloader, bricking

Facts:
- These vendor `35bd` IDs are listed in coolGi's beyond-cubed protocol notes, which say Bigscreen confirmed them, and on the LVRA wiki since 2026-06-12. [beyond-cubed] [lvra-6d4494f]

  | PID | Meaning |
  |---|---|
  | `0101` | Headset, normal |
  | `4004` | Headset firmware-update (bootloader) mode. HID packet `42` enters or exits it. |
  | `1001` | Headset error mode. No other detail is given. |
  | `0202` | Bigeye camera, normal |
  | `0282` | Bigeye DFU mode. HID packet `65 42` sent to the headset enters or exits it. |
  | `0105` | Audio strap |

- `4004` speaks a different protocol: 32-byte write packets with a CRC-8 checksum, and positions that start at `0x4040`. [beyond-cubed]
- Utility strings include: "Restarting into bootloader...", "Bigscreen Beyond is detected in bootloader mode", "Bootloader Firmware version:", "If stuck in bootloader, update firmware to recover", "Running integrity check on the firmware file", "Verifying update...", "Unable to verify the firmware update!" and "If you see this problem after multiple update attempts, please contact" support. The camera side has "If stuck in DFU, update firmware to recover". [local binary]
- `latest.beyondfw` header: the version string, then load offset `0x4040` and a length of `0x11dc0`. Next comes a Cortex-M vector table (SP `0x200048d0`, reset `0x004105b1`). [local file]
- On this headset, an aborted attempt in the VM ("loading to bootloader") left the headset on `4004` for about 60 s. It then came back as `0101` unchanged. [user observation]
- Bricking reports: one user said a new Beyond "bricked during the firmware update". It later worked when plugged into the PC directly, and they blamed the link box or cable. [threads] No other bricking or recovery reports were found. No public recovery tool exists beyond the Utility's reflash buttons and Bigscreen support.

Judgement:
- The application image starts above a reserved region of 0x4040 bytes. The bootloader can be re-entered, the Utility has an explicit "stuck in bootloader → update again" path, and the observed timeout returns to the application. Together these point strongly to a protected bootloader that survives an interrupted flash, so the flash can be retried. Whether that bootloader is in ROM or in write-protected flash is **unknown**. No source says, and the flash addresses only suggest a Microchip-SAM-style layout (flash at `0x00400000`).
- The real bricking risks are corrupting the config or memory regions (the per-headset calibration), and losing the backup files. Both are separate from the firmware flash.

## Q3. Linux path (Proton + PROTON_ENABLE_HIDRAW)

Facts:
- The LVRA wiki says to use Proton 10 or newer, or Proton Experimental. Set the launch options above and install udev rules for all five PIDs (it deliberately avoids `uaccess`). It also says "HMD firmware updates do work", while eye-tracking firmware updates work on Windows only. [lvra]
- That sentence was added on 2026-02-18 (commit `9d8b007`). At that time the recommended `PROTON_ENABLE_HIDRAW` held only `0x35BD/0x0101`, and `4004` was labelled "Firmware Mode?". The `4004`, `1001` and `0282` entries were added on 2026-06-12 (`6d4494f`). The wiki names no reporter, Proton build or firmware version for the successful update. [lvra git history]
- Proton issue #8672 is about `PROTON_ENABLE_HIDRAW` regressing in Proton 10 for joysticks. It does not mention the Beyond. A "services: Preserve proton-specific hidraw variables" fix landed in 2025, but users still reported failures in June 2026. A per-device `MODE="0666"` udev rule fixed one user's setup. [proton-8672]
- michaelkrauty/beyond-eyetracking-linux runs Utility 0.108.2 on Proton 10.0-4b, with `wineusb.sys=d` to avoid `winedevice.exe` PnP crashes. It lists "firmware/DFU modes" as unverified. [krauty]
- This host's Utility log under Proton shows HID traffic working (fan and temperature telemetry). It also shows "Target device VID_35BD&PID_0101 parent was not found." (the lighthouse-serial lookup) and "Fetching device version: VID_35BD PID_0202 … Device not found" (the camera version) every 5 s. [local utility.log]

Failure modes (judgement): `4004` not visible to the Utility (missing from the env var, or missing hidraw access). This is the same as the VM run: the headset times out back to `0101`, unchanged. `1001` not visible after a bad flash: the Utility cannot recover it until access is added. A Proton HID regression: the Utility never sees the headset at all.

Unknown: no first-hand, dated report of a successful Proton flash of the current firmware, and nothing from the Discord was indexed.

## Q4. Bigeye camera firmware

Facts:
- v54 is not fully UVC 1.1 compliant on Linux (MJPEG `Size Image: 0` → `VIDIOC_REQBUFS: Invalid argument`). Bigscreen supplied the custom `eyetracking_firm_0.5.5.dfu`, added to the wiki on 2026-07-11 with the note "official firmware update is in the works". The wiki says to flash it with the Utility on Windows (Advanced → Flash Eyetracking Firmware). [lvra] [go-bsb-cams]
- The wiki file is 889,008 bytes, sha256 `8a82a836…5ef79b`. Its DFU 1.0 suffix gives VID `35bd`, PID `0282` and bcdDevice `0x0055`. The Utility's bundled `eyetracking_firm.dfu` is 855,727 bytes with bcdDevice **`0x0053`**, older than the v54 on the camera. [local files]
- The Utility flashes the camera over libusb using standard DFU class descriptors: "DFU: Found interface with a DFU functional descriptor" and "Waiting for cameras to enter DFU mode...". [local binary]
- No source mentions dfu-util for the Bigeye.

Judgement:
- Under Proton the Utility can't do this. It needs libusb access to `0282`, and `PROTON_ENABLE_HIDRAW` exposes only HID. This matches the wiki's "Windows only".
- dfu-util would probably accept the file, since the suffix matches `35bd:0282`. Getting the camera into DFU mode still needs the HID `65 42` command sent to the headset, and nobody has reported it working. Treat it as untested.
- Reflashing the Utility's bundled backup would probably downgrade the camera to v53, if bcdDevice is the version.

## Q5. "Beyond firmware: loading…" in the VM

Facts:
- "loading..." is a Utility UI string. The log has no line for reading the firmware version on the host either, so missing log lines tell you nothing. [local binary, utility.log]
- beyond-cubed documents a firmware-version query: HID packet `2A`, answered with a null-terminated string. [beyond-cubed]
- In the VM the camera version reads correctly (v54), so device enumeration works there.

Unknown: why the headset version never loads. No source explains it. Candidate causes, none confirmed:
- (a) The version read waits on the lighthouse serial, which needs SteamVR's lighthouse console and a valid SteamVR folder.
- (b) The parent-device walk fails under passthrough, as it does on the host under Proton.
- (c) The `2A` HID query times out over QEMU passthrough.

The cheapest check is to install SteamVR in the VM and set the folder, without running it, then see whether "Lighthouse serial:" fills in.

## Risk assessment (judgement)

- **Headset firmware via Proton: low to moderate.** The bootloader is recoverable by design, but the Linux success report is thin and undated.
- **Headset firmware via the VM: moderate.** USB passthrough has to follow two re-enumerations, and the version display already fails there.
- **Camera firmware: moderate.** It is flashed by a Windows-only path, the 0.5.5 build is an unofficial interim one, and there is a "stuck in DFU" recovery string but no public recovery report.

## Sources

- [mybeyond] https://bigscreenvr.com/mybeyond/
- [kb-utility] https://bigscreen-inc.frontkb.com/en/articles/2700928
- https://bigscreen-inc.frontkb.com/en/articles/3771584
- [lvra] https://vronlinux.org/docs/hardware/bigscreen-beyond/
- [lvra git history] https://gitlab.com/lvra/lvra.gitlab.io (commits `9d8b007`, `6d4494f`, `f037494a` on `content/docs/hardware/bigscreen-beyond/_index.md`)
- [beyond-cubed] https://gitlab.com/coolGi/beyond-cubed/-/blob/425abdaba41169756b588297321551512153c88a/protocol.md#vidpid
- [proton-8672] https://github.com/ValveSoftware/Proton/issues/8672
- [krauty] https://github.com/michaelkrauty/beyond-eyetracking-linux
- [go-bsb-cams] https://github.com/LilliaElaine/go-bsb-cams/issues/3
- https://github.com/KerseyFabrications/bigscreen-beyond-linux
- [threads] https://www.threads.com/@adlett_astrea/post/DPX7PAfjf8j/
- [local binary / files / utility.log] `~/.local/share/Steam/steamapps/common/Bigscreen Beyond Driver/bin/` (Utility 0.108.2.74e8ef)

## Addendum, 2026-12-10: headset firmware updated from Linux

The recommended procedure worked on the first try. Steps: the headset released from the VM; `70-bigscreen-beyond.rules` (hidraw `1001` and `0282`); the Utility under the default GE-Proton with `PROTON_ENABLE_HIDRAW` set to all five IDs; a rear motherboard port; SteamVR closed. The Utility showed the firmware version (unlike the VM's endless "loading…"). Kernel log: bootloader `35bd:4004` at 08:14:00, back to `35bd:0101` at 08:14:42 and Bigeye at 08:14:44. The USB `bcdDevice` stays `1.00` across firmware versions, so only the Utility reports the real version.
