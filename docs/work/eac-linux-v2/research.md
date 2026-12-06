# Easy Anti-Cheat Linux v2 on demon — research (2026-12-06)

What it would take for a game using EAC Linux v2 to start on demon. Nothing is built: no game we play uses it yet.
Games on the older Proton EAC need none of this.

## What EAC Linux v2 is

Epic launched it on 2026-12-02 with Fortnite (beta, via Proton) as the only game. It is offered to other
developers once validated in a live game; games on the older Proton EAC can stay on it.
It loads no kernel module. An Epic systemd service (installed on first launch) and eBPF programs run while a
protected game runs, and the game only starts if the boot chain verifies:

- Secure Boot in user mode, booting a kernel signed with a key Epic trusts
- TPM 2.0 and measured boot
- IOMMU enabled
- kernel lockdown (integrity), signed modules only, kexec off, BPF LSM loaded

## Where a trusted kernel comes from

Epic signs nothing. It trusts a published list of distro signing keys: Canonical, Fedora, Universal Blue, Debian,
openSUSE/SUSE, Rocky, AlmaLinux, the Microsoft UEFI CA (shim), and CachyOS since November 2026.
The signature covers one exact binary, so a trusted kernel is a distro's prebuilt image, never one we build.
NixOS has no key on the list, and a key we enrol ourselves (sbctl db or MOK) is not trusted.
Out-of-tree modules such as NVIDIA's need a listed signature too, so the distro must also ship them prebuilt.
Our own db keys may stay enrolled; only the keys that verify the EAC boot must be listed, but every enrolled MOK
counts (demon has none: `mokutil --list-enrolled` is empty).

| Source of the kernel | Verdict |
|---|---|
| CachyOS `linux-cachyos-eac`, via eac-nix | chosen: same kernel family as demon, signed NVIDIA open modules, already packaged for NixOS |
| Ubuntu or Fedora signed kernel via Microsoft-signed shim | rejected: unpackaged for NixOS; Fedora ships no signed NVIDIA modules |
| Our own nix-built kernel, signed with our db key | impossible: our key is not on Epic's list |
| A NixOS project key | does not exist |

## demon today

| Requirement | demon | Source |
|---|---|---|
| Secure Boot, user mode, own keys in db | yes, via Lanzaboote | `bootctl status`; `hosts/common/optional/nixos/secureboot.nix` |
| TPM 2.0 | yes | `/sys/class/tpm/tpm0` |
| IOMMU | yes (31 groups) | `/sys/kernel/iommu_groups` |
| BPF LSM | yes | `/sys/kernel/security/lsm` |
| Lockdown | no (`none`) | `/sys/kernel/security/lockdown` |
| No initrd secrets | yes (`{}`) | `config.boot.initrd.secrets` |
| Trusted kernel | no: nix-built `linux-cachyos-bore-lto-zen4` | `hosts/nixos/demon/performance.nix` |
| Only signed modules | no: `mt7927`, `v4l2loopback`, `xone`, `xpad-noone`, `openrazer`, `nvidia-open` | `config.boot.extraModulePackages` |

## Shape in this repo

[eac-nix](https://github.com/d1shburn/eac-nix) (read at 7c6f4c4, 2026-12-04) fetches CachyOS's signed
`linux-cachyos-eac` 7.3.7, its NVIDIA open 620.85.02 modules and its signed systemd-boot as GPG-verified Arch
packages, and checks each against the CachyOS EAC CA. Its module forces that kernel, adds
`lockdown=integrity module.sig_enforce=1 kexec_load_disabled=1`, sets the LSM list, and wires Epic's
`easyanticheat_eos` service through nix-ld. It asserts no `boot.extraModulePackages` and no `boot.initrd.secrets`,
and replaces the boot-loader install step with one that refuses to run, so deployment goes through `eac-nix-esp`.
Its Epic service wiring follows Chaotic Nyx's `cachyos-eac.nix`.

A second config, `demon-eac`, is demon plus one module, booted from its own firmware entry:

```nix
# flake.nix
eac-nix = { url = "github:d1shburn/eac-nix"; inputs.nixpkgs.follows = "nixpkgs"; };

# hosts/flake-module.nix, beside the generated host configs
nixosConfigurations.demon-eac = self.nixosConfigurations.demon.extendModules {
  modules = [ ./nixos/demon/eac.nix ];
};

# hosts/nixos/demon/eac.nix (imported only by demon-eac)
{ inputs, lib, ... }: {
  imports = [ inputs.eac-nix.nixosModules.default ];
  programs.eac-nix = { enable = true; nvidia.enable = true; };
  boot.lanzaboote.enable = lib.mkForce false;
  # Only CachyOS-signed modules load under lockdown.
  boot.extraModulePackages = lib.mkForce [];
}
```

The normal demon imports `inputs.eac-nix.nixosModules.update` with
`programs.eac-nix.update = { enable = true; flake = self.outPath; configuration = "demon-eac"; }`. It rebuilds
`demon-eac` after each switch (one job, two cores) and publishes it only if the build succeeds; the normal boot
never depends on it.

### Why Lanzaboote is off in demon-eac

Secure Boot stays on in firmware for both boots; Lanzaboote is only the installer that signs our boot files.

| | Normal `demon` | `demon-eac` |
|---|---|---|
| Firmware Secure Boot | on | on |
| Boot files signed by | our key, via Lanzaboote | CachyOS EAC CA |
| Firmware trusts it because | our key is in db | the CachyOS cert is appended to db |

With Lanzaboote on, the EAC boot would load files signed with our key and fail Epic's check, and two installers
would write the same ESP.

### Lost in the EAC boot

Only CachyOS-signed modules load, so these are gone there (the normal boot keeps them):

- `xone`, `xpad-noone`: Xbox wireless dongle; Bluetooth controllers still work
- `v4l2loopback`: OBS virtual camera
- `openrazer`: Razer device control
- `mt7927`: the AP-mode patches; mainline still drives the Wi-Fi, wired is unaffected
- the zen4 LTO kernel tuning

NVIDIA stays at 620, above the 610 gpu-screen-recorder needs.

## One-time setup

1. Back up the ESP and the firmware db.
2. Append the CachyOS EAC CA to db, keeping our keys and Microsoft's:
   `sbctl enroll-keys --append --partial db --custom --ignore-immutable`, after checking its SHA-256 against
   `nix build 'eac-nix#ca'`. Some boards duplicate entries and then halt on a Secure Boot violation; keep a way to
   turn Secure Boot off in firmware.
3. Build `demon-eac` and its `eacEspTool`, then `sudo ./result-eac-tool/bin/eac-nix-esp install /boot ./result-eac`.
4. Create the firmware entry once:
   `sudo efibootmgr --create-only --disk <disk> --part <n> --label "NixOS EAC Gaming" --loader '\EFI\eac-nix\systemd-bootx64.efi'`,
   and check normal NixOS is still first in BootOrder.
5. Boot into it and install Epic's service with the official installer (`/usr/local/bin/easyanticheat_eos`).

To play: `sudo eac-nix-boot-next`, reboot; the next reboot returns to normal demon.

## Verifying a boot

Run in the EAC boot; eac-nix's DEPLOYMENT.md lists them.

```sh
uname -r                                                     # 7.3.7-2-cachyos-eac
cat /sys/kernel/security/lockdown                            # [integrity]
cat /sys/module/module/parameters/sig_enforce                # Y
sudo tpm2_eventlog /sys/kernel/security/tpm0/binary_bios_measurements   # verified by CachyOS EAC CA
systemctl status easyanticheat_eos.socket
journalctl -b -u easyanticheat_eos.service
nvidia-smi
```

## Removing it

From the normal boot: disable the updater and switch, delete the EAC firmware entry (`efibootmgr -b XXXX -B`),
`eac-nix-esp remove /boot`, uninstall Epic's service with its own uninstaller, then drop the input, the
`demon-eac` output and `eac.nix`. Leave the CachyOS cert in db unless removing it on purpose.

## Open questions

- Does the X870E Hero duplicate db entries on `--append`? Unknown until tried; the CachyOS wiki warns some boards do.
- Which game first? Fortnite runs through Epic's own launcher, not Steam; a Steam game adopting v2 would run
  through our Proton with no per-game change, but none has yet.
- eac-nix is one person's experimental project (one Fortnite report, whose first launch failed with
  "Unexpected error (#1)" before a retry worked). If it stalls, the same shape works from Chaotic Nyx's module.
- Epic's own FAQ and key list are login-walled; the key list here is quoted from the press.

## Sources

- [Epic: Introducing EAC Linux v2](https://onlineservices.epicgames.com/news/introducing-easy-anti-cheat-linux-v2) (login-walled; quoted via the press below)
- [9to5Linux: Fortnite on Linux with EAC via Proton](https://9to5linux.com/epic-games-brings-fortnite-to-linux-with-easy-anti-cheat-via-proton)
- [Linuxiac: Fortnite playable thanks to EAC v2](https://linuxiac.com/fortnite-is-finally-playable-on-linux-thanks-to-easy-anti-cheat-v2/)
- [Out of Games: Epic expanding EAC on Linux](https://outof.games/news/10155-epic-games-is-expanding-support-for-easy-anti-cheat-on-linux/) (key list, quoted from Epic's FAQ)
- [lavx: Epic rebuilds EAC for Linux](https://news.lavx.hu/article/epic-games-rebuilds-easy-anti-cheat-for-linux-targeting-fortnite-launch)
- [CachyOS wiki: Easy Anti-Cheat (Linux v2)](https://wiki.cachyos.org/configuration/easy_anti_cheat/)
- [TechPowerUp: CachyOS EAC v2 kernel with lockdown](https://www.techpowerup.com/354244/cachyos-announces-eac-linux-v2-compatible-kernel-with-lockdown)
- [GamingOnLinux: CachyOS dedicated EAC v2 kernel](https://www.gamingonlinux.com/2026/10/cachyos-linux-working-on-a-dedicated-kernel-for-supporting-easy-anti-cheat-v2/)
- [GamingOnLinux: CachyOS November 2026 release](https://www.gamingonlinux.com/2026/11/cachyos-november-2026-release-brings-support-for-easy-anti-cheat-linux-v2/)
- [eac-nix](https://github.com/d1shburn/eac-nix): README, DEPLOYMENT.md, `modules/default.nix`, `modules/service.nix`, `packages/` at 7c6f4c4
- [Chaotic Nyx `cachyos-eac.nix`](https://github.com/chaotic-cx/nyx/blob/main/modules/nixos/cachyos-eac.nix)
