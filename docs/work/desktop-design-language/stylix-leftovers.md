# Stylix cleanup: what is left

As of 2026-12-14, after `refactor(theming)` and `feat(tmux)`. Rule: an app is themed through stylix (its target, or a theme generated from `config.lib.stylix.colors`) or left on its own default.

## No stylix target, staying on Catppuccin for now

- JetBrains: Catppuccin plugin, theme, color scheme, code-screenshot background (`ide/jetbrains.nix`)
- codex: `tui.theme = "catppuccin-mocha"` (`ai/codex/default.nix`)
- prismantis: `theme = "catppuccin-mocha"`, colors already from stylix (`ai/claude-code/prismantis.nix`)
- Chromium: Catppuccin theme extension (`development/_chromium.nix`); stylix's chromium target is NixOS-only
- zed: `catppuccin-icons` and `icon_theme` (`ide/zed.nix`); stylix's zed target sets no icons

## Kept on purpose

- herdr: Catppuccin base theme with stylix accents
- Zen app icon (`zen-catppuccin-mocha-mauve.svg`)
- Standalone nvim package palette (`home/flake-module.nix`), which runs without stylix
- `base16Scheme = catppuccin-mocha` lines: these are the stylix palette itself

## Comments that go stale at the palette swap

Catppuccin surface-ramp notes in `visuals.nix`, `hyprlock.nix`, `walker.nix`, `primary/common/optional/stylix.nix`, `awsvpnclient.nix`, `ghostty/default.nix`. Wording: `agent-sidebar.nix` header, `herdr.nix`, `process-compose/default.nix`, Zen's Stylus/Catppuccin userstyles note.

## Hard-coded colors that skip stylix

| Where | Colors | Stylix target |
| --- | --- | --- |
| `core/cli/shells/nu/config.nix:52-61` | explore view `#1D1F21`, `#C4C9C6`, `#404040` | yes (nushell) |
| `optional/tools/flameshot.nix:9-12` | UI `#1C1C1E`, `#E5E5EA` | no |
| `optional/desktops/niri/default.nix:134-135` | borders `#7fc8ff`, `#505050` | no |

Fine as they are: black shadows and the OLED black screen, flameshot's drawing palette, VS Code log-level and Peacock brand colors, code-screenshot gradients.
