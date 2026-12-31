# Repository Conventions

## `FLAKE-UPDATE:` markers

Sometimes a bit of config exists only to work around a bug in whatever version a
flake input happens to be pinned at right now. Once that input gets bumped the
workaround is dead weight — but there's nothing to remind you, so it quietly
lives forever.

Tag those spots with a `# FLAKE-UPDATE:` comment (think `# TODO:`, but for
"delete me after the next bump"). Say what to remove and what has to be true
upstream before it's safe:

```nix
permittedInsecurePackages = [
  # FLAKE-UPDATE: drop once legcord bumps off this pnpm. legcord 1.2.4 pins
  # pnpm-10.29.2 (build-only, not in runtime closure) which carries
  # CVE-2026-48995 + 6 others.
  "pnpm-10.29.2"
];
```

Only tag things the _pin_ causes. A workaround for a permanent upstream design
choice isn't going away on a bump, so a marker there is just noise.

### Checking them

`just update` prints every marker after the inputs land, so the list is in front
of you at the moment it matters. Outside of an update, `just check-markers`
prints the same thing on demand.

Walk the list and delete whatever the bump fixed. Nothing is automatic — the
marker tells you where to look and what to look for, you still confirm it.

### Workarounds that patch a package

If the workaround is a package override rather than a line of config, it belongs
in `overlays/flake-update-workarounds/` instead. Those get a stronger check:
`just check-workarounds` builds each one against plain upstream nixpkgs and tells
you which now build fine on their own — no judgement call needed. See the header
of `scripts/check-flake-workarounds.sh` for the `CHECK-ATTR:` /
`CHECK-FLAKE-ATTR:` / `CHECK-CUSTOM-ATTR:` / `CHECK-RUNTIME:` lines it expects.
Packages from a flake input need the second — plain nixpkgs has a different
package under that name, or none.

### Our own packages

Our packages live in `pkgs/by-name/`: add `<name>/package.nix` (or `<name>.nix`);
a directory without one nests. They're one attr, `pkgs.addg`, so a workaround
patches the scope, one `overrideScope` per level:

```nix
addg = prev.addg.overrideScope (_: aprev: {
  decky = aprev.decky.overrideScope (_: dprev: { … });
});
```

Mark it `CHECK-CUSTOM-ATTR:` so `check-workarounds` builds the package without
our workarounds. Modules get the scope as `customPkgs` and our lib as
`customLib`, the same values as `pkgs.addg` and `lib.custom`. Why: ADR 0002.

## Optional modules and suites

Import optional modules through `lib.custom.optional.{hosts,home,primary}`. A
`.nix` file or a directory with `default.nix` is a module, any other directory
just groups them, and `_` hides a file. `just optional` lists everything.

A suite is a set of modules taken together, declared in `_suites.nix` in the
folder holding them; anything there it doesn't list is an add-on. Hosts import a
suite with `lib.custom.useSuite`, which brings its home half along. Every
`home/<user>/common/optional` besides `home/common` is a user tree, found by its
folder; a `_suites.nix` there adds that user's half to the same suite. `primary` goes
to the host's primary user, any other tree to the user it is named after, on hosts
that have that user.

A user tree's module at the same path as a shared home module comes along with
it: a primary home importing `optional.home.browsers.zen.core` also gets
`optional.primary.browsers.zen.core`. That holds for the user's host file, their
`common/core` and suites, not for a shared module importing another, so shared
modules never import a leaf that has a user half. A path is a module on both
sides or a namespace on both; a test fails otherwise. Why: ADR 0012.

A namespace holding a `core` module stands for it: importing
`optional.home.browsers.zen` imports `browsers.zen.core`, and any leaf in that
namespace, such as `optional.primary.browsers.zen.steamdb`, brings that core
along, both halves of it. Only the leaf's own namespace counts, never an
ancestor's, and the same three places expand it. Why: ADR 0026.

Order imports external, then host-local, then ours: suites, the root block, then
one `with` block per namespace.

```nix
imports = lib.flatten [
  inputs.hardware.nixosModules.common-pc-ssd
  ./hardware-configuration.nix
  (lib.custom.useSuite lib.custom.suites.gaming)
  (with lib.custom.optional.hosts; [nix-cache])
  (with lib.custom.optional.hosts.nixos.services; [openssh tailscale])
];
```

Home trees split by domain (`desktops/`, `services/`), never by platform; a
platform-bound home module says so with `lib.hm.assertions.assertPlatform`. Only
`hosts/common/optional` has `nixos/` and `darwin/`, because those are different
module systems. Why: ADR 0001.

## Module folders

A module stays one `.nix` file until it needs a second one: another part, a
script, a patch or tests. Then it becomes a folder named for it, with
`default.nix` as the module importing its parts and its tests in `tests/`:

```
modules/hosts/nixos/nix/git-sync/
├── default.nix   # the module; imports ./wake.nix
├── wake.nix
└── tests/
    ├── script.nix
    ├── check-newer.bats
    └── wake.bats
```

Importers then name the folder once (`(importWithLocal ./hosts/nixos/nix/git-sync)`),
and under `optional/` the import path stays the same, since `foo.nix` and
`foo/default.nix` are the same module. Don't give a new module's tests to a
namespace's `tests/`: a tests dir is one check, so it would mix suites.

## Overlay folders

Any change to upstream's code is an overlay, including for packages we package
ourselves in `pkgs/by-name/`: their `package.nix` builds upstream as published,
and each patch to it is an overlay on `pkgs.addg` (see Our own packages above).
Packaging that isn't upstream's code (a launcher, a wrapper, a `chmod`) stays in
the package. A patch to a vendored Go dependency sets `modPostBuild` and a new
`vendorHash` in its overlay.

Overlays sit in their domain folder (`overlays/common/desktop/`) as
`<package>-<change>.nix`, beside a `<package>-<change>.patch` if they need one.
Once a package's overlay files are more than one overlay and one patch, they
become a folder named for the package:

```
overlays/common/desktop/noctalia/
├── notification-header.nix   # each overlay named for its change, no prefix
├── notification-focus-app.nix
└── patches/
    ├── notification-header.patch
    └── notification-focus-app.patch
```

Patches go in `patches/`, other support files (`clickup/ignore-super.js`) beside
the overlay, and tests in the folder's `tests/`. The loader picks up every
`.nix` under `overlays/`, so moving a file needs no wiring.
`flake-update-workarounds/` stays flat for `just check-workarounds`. Why: ADR
0029.

## Tests

A test checks something we built, not a value we picked. The tmux agent link,
the zsh hook choosing an agent, and `hostsAddr` becoming ssh `Host` blocks get
tests. Which key file comes first, which hosts count as forges, or which
monitor a host has do not. Changing a personal choice never turns a test red.

Feed fixtures (a fake `hostSpec`, keys, monitors, games) into the real code, as
the Steam ReShade tests do. When an expected value has to come from config, read
it from the evaluated config instead of writing the literal. A test that only
says "my config is X" gets deleted, not rewritten.

Script tests are `.bats` files run by `harness.bats`. Why: ADR 0019.

## Hiding a Hyprland window

To send a window out of sight, tag it rather than giving it its own
`workspace = "special silent"` or `float` rule:

```nix
wayland.windowManager.hyprland.settings.window_rule = [
  {
    match.class = "^(App)$";
    tag = "+hidden";
  }
];
```

`home/common/optional/desktops/hyprland/_common/hidden-windows.nix` sends every
`hidden` window to the special workspace and floats it. Its rules are `mkAfter`:
Hyprland applies rules in order and sees a tag only once an earlier rule added it.
A hidden window's own `size` or `center` rules stay beside its tag.
