---
status: accepted
date: 2026-12-07
---

# A package with several overlay files gets a folder

## Context and Problem Statement

Overlays sat flat in their domain folder, each named `<package>-<change>.nix`
beside its patch. That reads fine for one overlay and one patch, but noctalia
had three overlays and three patches spread across six sibling files,
zsh-completion-sync one overlay with three patches, and ClickUp one overlay
with two scripts. Meanwhile `librepods/`, `t3code/` and `vscode/` were already
folders, so there was no single rule for when a package gets one.

## Considered Options

1. A package gets a folder named for it once its overlay files are more than
   one overlay and one patch.
2. Every overlay gets a folder, like a module that needs a second file.
3. Keep everything flat and rely on the `<package>-` prefix to group files.

## Decision Outcome

Chosen: option 1.

- Inside the folder, overlays drop the package prefix
  (`noctalia/notification-header.nix`), patches go in `patches/` as `librepods/` and `t3code/`
  already did, other support files sit beside the overlay, and tests go in the
  folder's `tests/`.
- Option 2 rejected: most overlays are a `.nix` and one `.patch`; a folder for
  each pair doubles the tree without making any file easier to find.
- Option 3 rejected: six interleaved files per package is what prompted this,
  and the prefix can't group tests, which need a `tests/` dir (ADR 0020).

### Consequences

- Good: everything that changes one package is one folder, including its
  tests, so ADR 0020's "a patch, its overlay and its test are one folder"
  holds per package rather than per domain.
- Neutral: the zsh-completion-sync suite moved into
  `overlays/common/development/zsh-completion-sync/tests/`, so its check name
  is no longer the `script:overlays:development` ADR 0020 quotes.
- Bad: a package crossing the threshold means renaming its files, which moves
  their history behind `git log --follow`.
- `flake-update-workarounds/` stays flat: `just check-workarounds` builds each
  file there on its own, and a workaround lives only until the next bump.
