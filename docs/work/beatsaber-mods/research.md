# Declarative Beat Saber mods: research

Gathered 2026-12-11 on demon.

## Current state

- Installed: Beat Saber `1.47.0_38915` (`BeatSaberVersion.txt`), buildid 27062452, vanilla (no `IPA/`, `Plugins/`, `winhttp.dll`).
- `home/common/optional/gaming/steam/games.nix` already has `beat-saber` (app 620980) with a DXVK `FLAKE-UPDATE` workaround.
- `modules/home/programs/steamvr/openxr.nix` points OpenXR at SteamVR for it.

## Which game versions can be modded

Counts of verified `steampc` mods from `https://beatmods.com/api/mods?gameName=BeatSaber&gameVersion=<v>&status=verified&platform=steampc`:

| Version | Mods | BSIPA / SongCore / BSML |
|---|---|---|
| 1.47.0, 1.46.0, 1.45.x | 20 (libraries only) | no |
| 1.44.1 | 111 | yes |
| 1.40.8 | 132 | yes |

BSIPA's BeatMods page lists 1.44.1 as its newest supported version. So 1.47.0 has to be downgraded before mods load.

Downgrade routes ([BSMG PC modding](https://bsmg.wiki/pc-modding.html)):

- Steam legacy betas exist only for 1.40.8, 1.37.1, 1.34.2 and 1.29.1 (for example `legacy1.40.8_unity_v2021.3.16f1`).
- Other versions, including 1.44.1, come through BSManager, which downloads depots with the user's Steam login.

## BeatMods API as a lock source

- Each mod version has `id`, `modVersion`, `zipHash` (md5), `contentHashes` (per-file paths), `dependencies` (mod-version ids) and `supportedGameVersions`.
- That's enough for a lock file: resolve the chosen mods plus their dependency closure for one game version, then fetch each zip with a sha256 hash.
- The BSIPA 4.3.6 zip (version id 1119) contains `IPA.exe`, `IPA/winhttp.dll`, `IPA/Libs/*` and `IPA/Data/Managed/IPA.{Injector,Loader}.dll`.

## Proton

- [BSMG Linux modding](https://bsmg.wiki/linux-modding.html) says injection needs `winhttp` set to `native,builtin` (Doorstop loads through `winhttp.dll`).
- steam-config-nix's `dllOverrides` covers this (`winhttp = "n,b"`), and its docs show the same override for Unity/Doorstop games.
- steam-config-nix also supports `betaBranch` and update behaviour per app, so the game version can be pinned too.

## Open

- What `IPA.exe` writes besides copying files out of `IPA/` (Doorstop config, version marker). Settle this by reading BSIPA's installer source, or by running it once on a scratch copy and diffing the result.

## Addendum: decision

Nix only installs the mod manager (`gaming/vr/beat-saber-mod-manager.nix`, the `bs-manager` package). Running the game fully declaratively would mean staying on 1.40.8 for good, because Steam serves no other version that can be modded. So BSManager owns the downgrade, the mods and the maps by hand.

## Addendum: mods custom maps need (2026-12-15)

Maps declare their requirements by mod name. These cover nearly all of them:

| Mod | What maps use it for | Verified on BeatMods |
|---|---|---|
| SongCore | loads custom levels at all | 1.29.1 – 1.44.1 |
| CustomJSONData | custom data in map files, needed by Heck | 1.29.1 – 1.44.1 |
| Heck | shared base for Chroma and Noodle | 1.39.1, 1.40.8 |
| Chroma | custom light and note colours | 1.39.1, 1.40.8 |
| NoodleExtensions | modcharts: moving notes, walls, player | 1.37.1 – 1.40.8 |
| MappingExtensions | precision and off-grid placement | 1.29.1 – 1.40.8 |
| Vivify | custom shaders and asset bundles | 1.40.8 only |

- Aeroluna/Heck `v2026-11-25` ships Heck 1.8.4, Chroma 2.9.23 and Noodle 1.7.22 builds for 1.44.1 on GitHub, but BeatMods hasn't approved them, so BSManager doesn't list them for 1.44.1.
- MappingExtensions and Vivify have no 1.44.1 build at all.
- So 1.40.8 is the newest version where BSManager installs every map mod.

## Addendum: one save history across Steam and BSManager (2026-12-15)

The game keeps plays, settings and controller profiles in `AppData/LocalLow/Hyperbolic Magnetism/Beat Saber` inside the Proton prefix. Steam and BSManager use different prefixes, so they keep different histories.

Findings (1.40.8, decompiled with ilspycmd):

- **Saves swap the file.** `BGLib.FileStorage/FileSystemFileStorage.cs:31-32` writes `<file>.tmp` and then calls `File.Replace(tmp, file, <file>.bak)`. A symlink on `PlayerData.dat` itself would be replaced on the first save, so only a link on the folder holds.
- **Older versions read newer saves.** `DataModels/PlayerDataFileModel.LoadFromJSONString` handles only the 1.0.1 format specially and reads anything else as its own. 1.40.8 accepts 1.47's `2.0.29` and drops fields it doesn't know the next time it saves.
- **No Steam Cloud copy.** There's no `userdata/*/620980`, so `StoragePreference.Cloud` saves stay local.
- **Both launchers run one hook.** Steam and BSManager both start the game through steam-config-nix's per-game wrapper for 620980, and `preHook` runs before Proton.

Chosen: the save folder lives at `$XDG_DATA_HOME/beat-saber/save-data`. A `preHook` on app 620980 links each known prefix's folder to it before every launch.

Rejected:

- **`home.file` link:** home-manager aborts activation when a reset prefix has recreated a real folder, and prefixes do get reset (`reset-steam-prefix`).
- **Steam's folder linked into BSManager's:** that ties the save to one tool's prefix, which can be reset or moved.
- **BSManager sharing Steam's whole prefix:** uninstalling the game in Steam deletes `compatdata/620980`.
- **Linking the file only:** `File.Replace` swaps the file out.
- **Launching only from BSManager:** games started from the SteamVR dashboard's library go through Steam.

The existing two histories need a one-time merge first. That's an imperative migration with both folders backed up beforehand.

## Addendum: the migration is part of the launch hook (2026-12-16)

This replaces the one-time imperative merge described above. `beat-saber-share-saves` (in `home/common/optional/gaming/vr/beat-saber-mod-manager/`) runs from app 620980's `preHook` on every launch and handles each prefix in order, BSManager first:

- **Prefix not built yet:** skipped.
- **Real save folder, no shared folder yet:** the folder becomes the shared one.
- **Real save folder, shared folder exists:** its `PlayerData.dat` merges in (`merge-player-data.jq`) and it fills in files the shared folder lacks. The folder itself is then kept under `merged-prefix-saves/`.
- **Link to anywhere else:** repointed at the shared folder.

So the first migration and any later prefix reset take the same path. On copies of the real saves, the hook's result is byte-identical to the dry-run merge: 90 level entries, 15 plays.
