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
