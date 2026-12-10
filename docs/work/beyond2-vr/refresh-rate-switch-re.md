# How the Bigscreen Utility switches a Beyond 2e between 75 Hz and 90 Hz

A static read of `BeyondHID.exe` (Utility 0.108.2, PDB path `HMDUtility\src\x64\Release\bin\BeyondHID.pdb`), done on 2026-12-10. Tools: rizin 0.9.1 (`aaa`), Ghidra 12.2 headless decompiler, and `objdump -d -M intel`. Nothing was sent to the headset and nothing was run.

## Summary

Picking a refresh rate does two things. It edits the tracking board's Lighthouse config, and it writes one TLV record into the headset's 512-byte HID config memory.

1. Look up the tracking board serial (`LHR-…`) from the Windows device tree.
2. If `lighthouse_config_backup_<LHR>.json` does not exist yet, `downloadconfig` into it and check that it parses as JSON.
3. `downloadconfig lighthouse_config_new.json`. Check that it contains `"device_class": "hmd"`, `"direct_mode_edid_pid": "1234"` and `"direct_mode_edid_vid": "BIG"`, and that it parses.
4. Set `eye_target_height_in_pixels` and `eye_target_width_in_pixels` with a text replace: **1920** for 90 Hz, **2544** for 75 Hz (and for 72 Hz).
5. Write the file back, check it parses, then `uploadconfig lighthouse_config_new.json`.
6. Read all 16 pages of the headset's config memory (feature report `00 55 <page>`). Check every record's CRC and that record 0x08 is present. Back the memory up once to JSON. Set **record 0x0D to one byte: `00` = 75 Hz, `01` = 90 Hz, `02` = 72 Hz**. Re-encode the memory, write all 16 pages with `00 57 <page> <32 bytes>`, then commit with `00 56`.

Every lighthouse_console session sends `serial <LHR>\r\n`, then the command, then `exit\r\n` on stdin. Every HID packet is a SetFeature with report ID 0, padded to the 65-byte feature report. The refresh change does not need **Save Settings**. Save Settings writes other records (0x02, 0x03, 0x0A, 0x0E, 0x0F) through the same memory-write path. The Utility sends no reboot after a refresh change.

| Claim | Confidence |
| --- | --- |
| Order of steps, the lighthouse_console command lines, the JSON edits and values | High (decompiled) |
| Record 0x0D, values 0/1/2 → 75/90/72 Hz | High (index map at `0x1400ea78e`) |
| Packet bytes `00 55 p`, `00 57 p +32 bytes`, `00 56`; SetFeature rather than an output report | High |
| Padding to 65 bytes on the wire | Medium (inferred: HidD_SetFeature needs the full report length, and hidapi pads) |
| Whether the headset applies the new mode at once or only after a power cycle | **UNKNOWN** |

## 1. Entry point: the UI handler

`fcn.1400f0840` (settings page) at `0x1400f0a1c`…`0x1400f0ee8` (decompiled):

```c
if (combo_changed /* FUN_140101970: "Display Refresh Rate" combo */) {
  if (DAT_1401e1c20 == 0) {            // lighthouse serial length
    MessageBoxW(..., str(0x16) /* "Could not find the lighthouse serial. Reconnect your headset and try again." */, str(0x57) /* "Error" */);
    return;
  }
  DAT_1401e2208 = 1;                    // busy, shows "Changing refresh rate..." (id 0x4f)
  settings+0x370 = settings+0x228;      // combo index 0/1/2
  _beginthreadex(..., FUN_1400e2cd0 /* -> FUN_1400d9af0 */, ...);
}
```

Combo index ↔ label comes from the settings map built at `0x1400ea773`:

```
1400ea773: mov DWORD PTR [rbp-0x80],r15d        ; key 0
1400ea78e: mov DWORD PTR [rbp-0x78],0x7a683537  ; "75hz"
1400ea799: mov DWORD PTR [rbp-0x58],0x1         ; key 1
1400ea7b1: mov DWORD PTR [rbp-0x50],0x7a683039  ; "90hz"
1400ea7bc: mov DWORD PTR [rbp-0x30],0x2         ; key 2
1400ea7d7: mov DWORD PTR [rbp-0x28],0x7a683237  ; "72hz"
```

The UI string table lists the items in the same order: id 0xa6 "75Hz", 0xa7 "90Hz", 0xa8 "72Hz" (`0x1400ac168`…`0x1400ac1b2`). `refresh_rate` in `beyond_settings.json` stores the string, mapped back to the index at load (`fcn.1400d4030`, `"refresh_rate"` xref `0x1400d4417`).

## 2. The worker: `fcn.1400d9af0`

Thread proc `0x1400e2cd0` calls it. `ctx = *(param_1+8)` is the settings object. `ctx+0x148` is the full path to `<SteamVR>\tools\lighthouse\bin\win64\lighthouse_console.exe`. `DAT_1401e1c10` holds the LHR serial. Every file is relative to the Utility's working directory, and lighthouse_console inherits that directory (`lpCurrentDirectory = NULL`).

### 2.1 Running lighthouse_console: `fcn.1400cbe50(…, serialLine, consolePath, cmdLine)`

Decompiled:

```c
CreatePipe(stdin); CreatePipe(stdout);
CreateProcessW(consolePath, NULL, ..., bInheritHandles=1, CREATE_NO_WINDOW /*0x8000000*/, ..., STARTF_USESTDHANDLES);
if (serialLine.size) WriteFile(stdin, serialLine);   // "serial LHR-XXXXXXXX\r\n"
WriteFile(stdin, cmdLine);                           // e.g. "downloadconfig lighthouse_config_new.json\r\n"
ReadFile(stdout, buf, 0x1000);                       // one read; the output is not parsed
WriteFile(stdin, "exit\r\n", 6);                     // bytes at 0x1401a6d74: 65 78 69 74 0d 0a
while (GetExitCodeProcess == STILL_ACTIVE) Sleep(1);
return true;
```

The serial line is built at `0x1400d9e0c`: `"serial " + DAT_1401e1c10 + "\r\n"` (`0x140192740` = `0d 0a`).

A Linux equivalent of each session:

```sh
printf 'serial %s\r\n%s\r\nexit\r\n' LHR-8348EF53 'downloadconfig lighthouse_config_new.json' | lighthouse_console
```

### 2.2 Step order (decompiled, `0x1400d9b17`…`0x1400db25e`)

| # | Action | Failure (MessageBox string id) |
| --- | --- | --- |
| 1 | Backup name `lighthouse_config_backup_<LHR>.json` (`0x1400d9c10`, `0x1400d9d58`). If the file **does not exist**: run `downloadconfig lighthouse_config_backup_<LHR>.json`, then `FUN_1400cb060(path, 10)` (up to 10 tries, 100 ms apart, to open and JSON-parse it) | lighthouse_console failed: id 9 "Failed to download config backup. Please try again." (0x2). Parse failed: same text (0x1), and the backup is deleted with `DeleteFileW`. |
| 2 | `DeleteFileW(L"lighthouse_config_new.json")`, progress 25 % | |
| 3 | Run `downloadconfig lighthouse_config_new.json\r\n` (`0x1400da486`) | id 0x1a "Failed to download config." |
| 4 | Wait for the file: up to 10 × `Sleep(500)` (`0x1400da51e`) | id 0x1a (0x1) |
| 5 | Read the whole file into a string. Each of these literal substrings must be present (`FUN_1400a2bc0` = find): `"device_class": "hmd"`, `"direct_mode_edid_pid": "1234"`, `"direct_mode_edid_vid": "BIG"` | id 0xa "Failed to read headset config. Please try again." |
| 6 | Progress 50 %. `FUN_1400cb060(L"lighthouse_config_new.json", 3)` JSON parse check | id 0xc "Failed to validate config…" (0x1) |
| 7 | Text edit (below) | |
| 8 | Write the string back to `lighthouse_config_new.json` (`FUN_1400dfb40`, mode 0x10) | id 0x19 "Failed to stage new config." |
| 9 | JSON parse check again (3 tries) | id 0xc (0x2) |
| 10 | Run `uploadconfig lighthouse_config_new.json\r\n` (`0x1400daf93`) | id 0x18 "Failed to upload new config to device." |
| 11 | Progress 75 %, `Sleep(500)` (`0x1400daff9`), progress 100 %, busy flag cleared | |
| 12 | HID memory write of record 0x0D (section 3) | logged only |

### 2.3 The JSON edit (step 7)

It is a textual replace of the **first** occurrence, not a JSON rewrite. `idx = ctx+0x228` (0 = 75, 1 = 90, 2 = 72):

```c
pos = find(json, "\"eye_target_height_in_pixels\"");                // 0x1400da975
if ((idx & ~2) == 0)  json.replace(pos, 0x23, "\"eye_target_height_in_pixels\": 2544");
else if (idx == 1)    json.replace(pos, <to end of value>, "\"eye_target_height_in_pixels\": 1920");
pos = find(json, "\"eye_target_width_in_pixels\"");                 // 0x1400dabfc
if ((idx & ~2) == 0)  json.replace(pos, 0x22, "\"eye_target_width_in_pixels\": 2544");
else if (idx == 1)    json.replace(pos, 0x22, "\"eye_target_width_in_pixels\": 1920");
```

The fixed lengths 0x23/0x22 assume the existing value is exactly `": NNNN"` (one space, four digits). Nothing else in the file is changed. A JSON-aware reimplementation that sets `device.eye_target_height_in_pixels` and `device.eye_target_width_in_pixels` gives the same result.

## 3. HID config memory

### 3.1 Transport: one queue, sent from the HID thread

Every command helper builds a `std::string`, locks `obj+0x40` and pushes the string onto the vector at `obj+0x90`. The HID thread `fcn.14009ced0` drains the queue (`0x14009d0d0`):

```
14009d0e5: mov  r8, [rdx+0x10]          ; length = string size
14009d0e9: cmp  eax, 2                  ; obj+0x1c device type
14009d0ec: jnz  14009d104
  ...       call hid_write              ; type 2 only (35bd:4004)
14009d104: ...
14009d112: call [hidapi.dll!hid_send_feature_report]   ; types 1/3
```

Device type comes from `hid_open` order at the thread start: `35bd:0101` → 1 (or 3 after a check in `FUN_14009f310`), `35bd:4004` → 2, `35bd:1001` → 4. **The Beyond (`35bd:0101`) is driven with feature reports (HidD_SetFeature).** Byte 0 is report ID 0, byte 1 is the command. The strings are short (2, 3 or 35 bytes). On Windows HidD_SetFeature needs the full report length, so the Linux equivalent is `HIDIOCSFEATURE` with a 65-byte buffer, zero padded. This matches the 65-byte packets the community tools send. The queue is drained in one burst with no delay between packets.

Replies arrive as **input reports** through `hid_read` on the same handle, and the thread switches on byte 0 (the echoed command).

Known commands, from their builders at `0x14009aee0`…`0x14009ce05`:

| Bytes | Builder | Meaning |
| --- | --- | --- |
| `00 46 pct` | `0x14009b0f0` | fan (known) |
| `00 49 hi lo` | `0x14009b200` | brightness (known) |
| `00 4C r g b` | `0x1400f216f` | LED (known) |
| `00 55 page` | `0x14009b510` | read config page (page = 0..15) |
| `00 57 page d0..d31` | `0x14009c9c0` | write config page |
| `00 56` | `0x14009c9c0` | commit config write |
| `00 43` | `0x14009c3b0` | sent by the "Restart Beyond" button in normal mode (`0x1400fd633`) and 1 s after other settings dialogs finish (`0x1400f31e8`). Likely a reboot. |
| `00 42` | `0x14009b310` | "Restart Beyond" on the bootloader page (`0x1400fc67d`) |
| `00 2A`, `00 5A x`, `00 65 42` | | status queries, not involved here |

### 3.2 Memory layout and format

- 512 bytes at `obj+0x320` (size set at `0x14009ac76`: `mov DWORD PTR [0x1401e1910],0x200`), 16 pages of 32 bytes.
- A sequence of records `[tag][len][value × len][crc8]`, ended by tag `0xFF`. Unused bytes are `0xFF` (the blob is memset to 0xFF before re-encoding, `0x14009cb69`).
- CRC-8 over `tag, len, value…`: init `0xFF`, poly `0x07`, MSB first, no final XOR (`0x14009c50e`…`0x14009c554`):

```
14009c520: xor  al, [r9]            ; crc ^= byte
14009c530: add  cl, cl              ; crc << 1
14009c53e: xor  al, 0x7             ; ^ 0x07 if the top bit was set
14009c545: cmovns eax, edx
```

### 3.3 Reading: `fcn.1400cc290` (decompiled)

```c
if (busy_flag DAT_1401e220a) return false;  busy = 1;
for (attempt = 0; ; attempt++) {
  if (attempt > 2) { log("Failed to verify memory configuration before write: Aborting"); return false; }
  for (page = 0; page < 16; page++) {
    obj[0x30] = page; queue("00 55 page");          // FUN_14009b510
    wait until obj[0x30] == 0xFF, at most 1000 x Sleep(1)   // "HID read timeout: bailing"
  }
  if (all CRCs valid /* FUN_14009c4b0 */) {
    parse records /* FUN_14009c5a0 */;
    if (record with tag 0x08 has non-empty value) break;   // "HID configuration verified"
  }
}
```

Reply handler (`fcn.14009ced0`, `case 0x55`): input byte 0 = `0x55`, **bytes 2..33 = the 32 data bytes**, stored at `blob + page*32`. The page is taken from `obj+0x30`, not from the reply. Byte 1 is not read.

Then, once only, the records are backed up as JSON to `<ctx+0x1c8 path>_<HMD serial>.json` if that file does not exist yet ("Writing backup to: ").

### 3.4 Writing: `fcn.14009c9c0`

```c
merge: for each new record, replace the value of the existing record with the same tag, else append
memset(blob, 0xFF, 512)
re-encode every record in order: tag, len, value, crc8
if (offset >= 512 after any record) return;           // abort, nothing sent
for (page = 0; page < 16; page++) queue("00 57 page" + blob[page*32 .. +32]);  // 35 bytes
queue("00 56");                                       // 2 bytes
```

Disassembly of the two packet builders:

```
14009cd10: mov WORD PTR [rbp-0x28],0x5700   ; "\x00\x57"
14009cd16: mov ecx,0x3                      ; size 3
14009cd1f: mov BYTE PTR [rbp-0x26],r12b     ; page
14009cd37: lea esi,[rdx+0x11]               ; then append 0x20 bytes of blob
14009cde6: cmp r12d,0x10                    ; 16 pages
14009cdff: mov WORD PTR [rbp-0x28],0x5600   ; "\x00\x56"
14009ce05: mov QWORD PTR [rbp-0x18],0x2     ; size 2
```

### 3.5 The refresh-rate record (`0x1400db189`…`0x1400db259`)

```
1400db18d: movzx ecx,BYTE PTR [rax+0x370]   ; combo index 0/1/2
1400db194: mov   QWORD PTR [rbp+0x4f0],0x1  ; value length 1
1400db19f: mov   BYTE PTR [rbp+0x4e0],cl    ; value byte
1400db1fc: mov   BYTE PTR [rbp+0x588],0xd   ; tag 0x0D
1400db259: call  0x1400cc290                ; read, verify, back up, merge, write, commit
```

So the record is `0D 01 vv crc` with `vv` = `00` (75 Hz), `01` (90 Hz) or `02` (72 Hz). The CRC is computed over `0D 01 vv`.

### 3.6 Save Settings (`0x1400f3290` → `fcn.1400ccbc0` → `fcn.1400cc290`)

Save Settings writes records **0x02** (LED RGB, 3 bytes), **0x03** (fan, 1 byte), **0x0A** (brightness, 2 bytes little-endian), **0x0E** (2 bytes from `ctx+0x268`), and **0x0F** (bool from `ctx+0x26c`), through the same read-merge-write-commit path. It does **not** write 0x0D. The refresh write makes its own `00 56` commit, so Save Settings is not needed for the refresh rate to persist.

## 4. Safety checks to copy

1. Lighthouse serial known (`LHR-…`), else stop.
2. Keep a backup of the tracking-board config before the first change, and check it parses.
3. Check the downloaded config is the HMD's: the three literal strings above.
4. Check the JSON parses before and after editing.
5. Read all 16 HID pages, verify every CRC, and require record 0x08 to be non-empty. Retry up to 3 times, then abort.
6. Back up the HID records before the first write.
7. Change only record 0x0D, keep the other records and their order, and abort if the encoding reaches 512 bytes.
8. One HID config operation at a time (the busy flag `DAT_1401e220a`).

The Utility never reads record 0x0D back to show the current mode. The combo shows `refresh_rate` from `beyond_settings.json`. A reimplementation can read 0x0D first and skip the write if it already matches.

## 5. Follow-ups after the change

- The worker sends no reboot (`00 43`/`00 42`), no delay beyond the 500 ms after upload, and no reconnect prompt.
- Whether the display switches mode at once, only after SteamVR restarts, or only after a headset power cycle: **UNKNOWN** from static analysis. The EDID change would have to come from the headset's firmware.

## 6. "Fetching lighthouse serial": the device-tree path (why it fails under Proton)

`fcn.14009f650`, called from the HID thread at `0x14009d351`. It runs at most every 5 s, and only when:

- the HID device type is 1 (`35bd:0101` opened),
- the headset model is known, and
- no serial has been found yet (`obj+0x310 == 0`).

The model comes from `fcn.1400dc800`: the first 4 characters of the HMD serial `DAT_1401e1bf0` give `"BS2E"` if they match the constant at `0x140198a50`, else the first 3 characters. The HMD serial is filled from HID replies; if it is empty the lookup is skipped silently. A result is accepted only if it contains `"LHR"`.

**No IOCTLs, no cfgmgr32 (`CM_*`), no HidD_GetSerialNumberString, and no CreateFile on a hub.** The only Win32 calls are SetupAPI. The import table has no DeviceIoControl, CM_* or HidD_* entries, and no such names exist as strings for GetProcAddress. The calls, in order:

1. `SetupDiGetClassDevsW(NULL, L"USB", NULL, DIGCF_PRESENT|DIGCF_ALLCLASSES /*6*/)` (`0x14009f6cb`). It enumerates every present device whose enumerator is `USB`.
2. **Find the headset** (loop `0x14009f9c3`…`0x14009fcbe`, `SetupDiEnumDeviceInfo`). For each device, read through `SetupDiGetDeviceRegistryPropertyW` (wrapper `fcn.14009f3e0`, 2 KiB buffer; only the first string of a MULTI_SZ is used):
   - `SPDRP_HARDWAREID` (1) must **contain** `VID_35BD&PID_0101` (case-sensitive wchar search).
   - `SPDRP_CLASSGUID` (8) must **contain** `36fc9e60-c465-11cf-8056-444553540000` (the USB device class, lower case). This picks the composite parent node, not its `HIDClass` interface children.
   - Then it reads `SPDRP_LOCATION_PATHS` (0x23) (`0x14009fbe8`) and strips trailing `#…` components (`fcn.14009f520`): **1** for model `BS1`, **2** otherwise (so 2 for a 2e). Log: `Using device's root hub: <path> from <n> level(s).`
   - If no device matches, or the stripped path is empty, the log says **`Target device VID_35BD&PID_0101 parent was not found.`** (`0x14009fcea`). That is the line seen under Proton. A failed property read also logs `Failed to get device property: <n> Error: <err>` first.
3. **Find the tracking board** (second enumeration, loop `0x14009fea6`…`0x1400a0546`):
   - `SPDRP_HARDWAREID` must contain `VID_28DE&PID_2300`, and `SPDRP_CLASSGUID` must contain the USB class GUID.
   - Its `SPDRP_LOCATION_PATHS`, with 1, 2 or 3 trailing components stripped, must **equal** the headset's stripped path (`0x1400a0060`…`0x1400a0256`). Log: `Found matching tundra device with root hub: …`
   - If none matches: `Device not found` (`0x1400a055c`).
4. `SetupDiGetDeviceInstanceIdW(…, 0x200 chars)` (`0x1400a0138`) on the matching tracking board. The regex `LHR-[A-Za-z0-9]+` (`0x140198cf0`) runs over the **instance ID**, e.g. `USB\VID_28DE&PID_2300\LHR-8348EF53`. Windows uses a device's USB iSerial as its instance ID. Log: `Found lighthouse serial: LHR-…`

"could not retrieve serial string descriptor" (`0x140195310`, in `fcn.14007c6d0`) is **not** on this path. It belongs to the libusb DFU enumeration for the eye-tracking cameras ("DFU: Getting device list").

To make the Utility's own lookup succeed under Proton, Wine must present:

1. a `USB`-enumerated devnode with hardware ID `USB\VID_35BD&PID_0101…`, class GUID `{36fc9e60-c465-11cf-8056-444553540000}` and a `LocationPaths` property with at least 3 `#` components;
2. a `USB\VID_28DE&PID_2300\LHR-…` devnode with the same class GUID, whose location path minus 1–3 components equals (1) minus 2;
3. the HMD serial over HID, so the model check passes.

Which of these Wine is missing is not settled. The cheapest check: run the Utility with `WINEDEBUG=+setupapi` and look for `SPDRP` 1/8/0x23 queries returning errors, or for no `VID_35BD&PID_0101` device under the `USB` enumerator. Even with a serial, steps 2.2/1–10 also need the Windows `lighthouse_console.exe` to reach the tracking board through Wine.

## Evidence index

| What | Address |
| --- | --- |
| UI spawns the worker | `fcn.1400f0840` `0x1400f0ee8` (`lea r8, 0x1400e2cd0`) |
| Refresh worker | `fcn.1400d9af0` |
| lighthouse_console runner | `fcn.1400cbe50` |
| JSON validate with retries | `fcn.1400cb060` |
| HID config read/verify/backup/write | `fcn.1400cc290` |
| Page write + commit | `fcn.14009c9c0` |
| Record parser / CRC check | `fcn.14009c5a0` / `fcn.14009c4b0` |
| HID thread (open, queue drain, `hid_read` dispatch) | `fcn.14009ced0` |
| Save Settings records | `fcn.1400ccbc0` |
| Lighthouse serial lookup | `fcn.14009f650` (helpers `fcn.14009f3e0`, `fcn.14009f520`, `fcn.1400dc800`) |
