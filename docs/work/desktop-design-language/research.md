# Desktop design language: moving off the default rice

Researched on 2026-12-14 because the desktop reads as "too default". This note records why it reads that way, four directions that keep the two things Add has pushed back on before (high contrast and a heavy drop shadow), and which knobs each direction needs in Hyprland, Noctalia and stylix.

## Why it reads as default

Today's stack, from `home/primary/common/optional/stylix.nix` and `personal/visuals.nix`:

| Slot | Current pick |
| --- | --- |
| Design system | Material 3 (circular corners, pills, M3 easing tokens) |
| Palette | Catppuccin Mocha |
| Shell | Noctalia (Quickshell lineage) |
| UI font / mono | Lexend / RobotoMono Nerd Font |
| Cursor / icons | Bibata Modern Classic / Papirus-Dark |
| Wallpaper | KDE Plasma "Nexus" |

Every slot holds the most common choice. The ready-made Quickshell shells that dominate 2026 Hyprland ricing (end-4's illogical-impulse, Caelestia, DankMaterialShell, Noctalia) are all Material 3 with tonal color. [R1, R2, R3] So M3 + Catppuccin + a pill bar is the shared baseline, not a choice.

## Constraints carried forward

- **Contrast:** Add prefers material-darker's flat #212121 surface over Mocha's violet ramp (memory `user_theming_taste`).
- **Depth:** shadows keep real weight; when a system says flatten, weight up instead.
- **Accepted readily:** shape and motion changes.
- **Colors come from stylix** (`config.lib.stylix.colors`), never hardcoded.

## Palette contrast (computed, WCAG formula, tinted-theming base16 files)

| Scheme | base00 | text (05) | accent (0D) | red (08) |
| --- | --- | --- | --- | --- |
| catppuccin-mocha (current) | #1e1e2e | 11.34:1 | 7.79:1 | 7.08:1 |
| material-darker | #212121 | 15.63:1 | 7.01:1 | 5.63:1 |
| oxocarbon-dark | #161616 | 16.43:1 | 7.65:1 | 5.44:1 |
| black-metal | #000000 | 11.67:1 | 5.92:1 | 5.30:1 |
| kanagawa-dragon | #181616 | 10.76:1 | 6.90:1 | 5.21:1 |
| gruvbox-dark-hard | #1d2021 | 9.56:1 | 6.09:1 | 4.77:1 |

oxocarbon-dark and material-darker beat Mocha on body-text contrast by about 40%. Accents shouldn't all reach 7:1, or the hues stop being distinguishable from each other. [P1]

## What the tools can do

| Knob | Hyprland 0.57 | Noctalia 5.6.0 | Evidence |
| --- | --- | --- | --- |
| Hard (zero-blur) offset shadow | Yes: `decoration:shadow:sharp = true` plus `offset` | No. Shadows are SDF-softened copies; config sets only `shell.shadow.direction` and `alpha` | [H1, H2]; `example.toml:63-65`, `src/shell/bar/bar.cpp:3537` |
| Corner radius | `decoration:rounding`, `rounding_power` | Global `shell.corner_radius_scale` (0 = square) plus per-surface `radius` | `example.toml:13,418,475` |
| Thick borders | `general:border_size` | `border_width` on panels, toasts, OSD, bar capsules (0–8 px) | `example.toml:71,210,239,437` |
| Motion | Bezier curves only, no springs | `shell.animation.speed` only | `example.toml:59-61` |

## Directions

### A. Material 3 Expressive, pushed hard

Keep the current system and move to its 2025 revision: bolder shapes and shape morphing, more saturated color with more tonal contrast between surfaces, and spring motion that overshoots on spatial moves but never on color or opacity. [M1, M2, M3] Swap Catppuccin for a seed palette with a flat neutral surface (material-darker, or a seed taken from a new wallpaper).

- **Changes:** palette, overshoot beziers to fake springs (`0.34, 1.56, 0.64, 1`-style), larger radius contrast between small and large surfaces, a heavier emphasized type weight.
- **Cost:** stays in the Material family every Quickshell rice uses, so it reads as "better default" rather than distinct. Hyprland has no springs, only overshoot curves.

### B. Neo-brutalist

Thick solid borders (2–4 px), hard offset shadows with zero blur, flat saturated accents, square or near-square corners, heavy grotesk type. A blur radius of any size collapses it back into flat design. Pressed states move the element into its shadow. [B1, B2, B3]

- **Changes:** Hyprland `shadow.sharp = true`, `offset = 6 6`, opaque black shadow; `border_size = 3`; `rounding` 0–4; Noctalia `corner_radius_scale = 0`, `border_width` up everywhere; GTK CSS swapped from pills to squares.
- **Cost:** Noctalia cannot draw a hard shadow, so the bar and panels need a patch (an overlay under `overlays/`) or keep soft shadows that clash with the windows. Most opinionated of the four; a big visual change.
- **Fit:** strongest match for "shadow with real weight" and high contrast.

### C. Industrial monochrome

Near-black ground, white text, color only as a signal (one red accent for record, alert, urgent), dot-matrix display type for clocks and big numbers, monospace labels, segmented meters and instrument-style widgets. Drawn from 1980s terminals and transparent hardware; Nothing OS is the best-known current example. [I1, I2] This would be our own take on the vocabulary, not a copy of that brand.

- **Changes:** a custom base16 scheme (grayscale ramp plus one red), Geist + Geist Mono (both in nixpkgs), a dot-matrix display face for the bar clock and lock screen (Doto is not in nixpkgs, so we would package it), square-ish corners.
- **Cost:** almost no hue, so app syntax highlighting needs its own palette or goes muted. Soft shadows suit it, so Noctalia needs no patch.

### D. Carbon / Swiss grid

IBM's Carbon system, which the oxocarbon palette and IBM Plex fonts come from: square corners, strict 8 px grid, 2 px focus outlines, one blue accent, type-led hierarchy. oxocarbon-dark has the highest text contrast of the candidates (16.43:1).

- **Changes:** `oxocarbon-dark` scheme, IBM Plex Sans + BlexMono Nerd Font (both in nixpkgs), radius 0–2, gaps snapped to multiples of 8.
- **Cost:** Carbon's own spec is nearly shadowless, so the shadow gets weighted up against it, as the taste memory says to. Reads as calm and corporate rather than playful.

## Addendum (2026-12-14): A mixed with Apple's Liquid Glass

Add liked A and asked to mix in Apple's current language. This supersedes A as the leading direction.

### What Liquid Glass is, as of the 27 releases

- **Glass is the control layer only.** It is for controls and navigation floating above content (bars, sidebars, buttons, widgets), never content itself, and glass never stacks on glass. [G1, G2]
- **Concentric shapes.** Three kinds: fixed radius, capsule (radius = half the height), and concentric (radius = parent radius − padding). On desktop, capsules are for standout actions only, not every control. [G3]
- **The 2026 revision pulled back toward legibility.** iOS/macOS 27 lowered default transparency, diffuses busy content more, added a darkened edge around glass with brighter specular highlights, and added a slider from "ultra clear" to "fully tinted". [G4, G5]
- **macOS 27 windows:** a tighter, more uniform corner radius than macOS 26, new window shadows, and an active window that is easier to pick out. How the shadows changed isn't reported. [G6]

The revision matches Add's taste: more tint (contrast) and a darker edge plus stronger shadow (depth). The ultra-clear end of the slider doesn't match, so we don't follow it.

### What carries over, and how

| Liquid Glass rule | Here | Knob |
| --- | --- | --- |
| Glass only on chrome | Bar, panels, launcher, toasts, OSD get heavily tinted blur; windows stay opaque | Noctalia `shell.panel.transparency_mode = "glass"`, `background_opacity` ≈ 0.8 with `compositor_blur` |
| Darkened edge + specular rim | A light top rim fading to a dark lower edge on glass surfaces and the active window | Hyprland `col.active_border` takes a gradient with an angle; Noctalia `border_color` takes one color only, so its rim is flat |
| Concentric radii | Inner radius = outer − padding everywhere: bar 20 / padding 8 → capsules 12; window 14 → GTK cards and popovers 14 − inset | `bar.main.capsule_radius`, `gtk.extraCss`, `corner_radius_scale` |
| Tighter window corners | Windows 20 → about 14; pills kept for standout actions such as the active workspace | `decoration:rounding` |
| Clearer active window | Inactive windows lose shadow weight and border, so the focused one lifts | `shadow.color_inactive`, `col.inactive_border` |

### Conflicts to settle

- **Terminal translucency.** Today only the terminal is translucent, and the terminal is content. Liquid Glass says opaque. It's a taste call either way.
- **No lensing or refraction.** Neither Hyprland nor Noctalia can bend the backdrop; blur, tint, rim and shadow are the parts we can do.
- **Contrast on glass:** keep text on tinted glass at 7:1 or better against the darkest likely backdrop, which needs the high-tint end (opacity ≥ 0.8).

## Addendum 2 (2026-12-14): very transparent applications

Add wants application windows nearly clear, not just the shell. This overrides addendum 1's "windows stay opaque" and Apple's content-stays-opaque rule; the rest of A + Glass stands.

### Contrast holds if the blur darkens the backdrop

Computed with the WCAG formula: text #EEFFFF over a #212121 surface at opacity `a`, composited over a backdrop dimmed by Hyprland's `blur.brightness`.

| blur.brightness | backdrop | a = 0.3 | a = 0.5 | a = 0.7 |
| --- | --- | --- | --- | --- |
| 0.8 (current) | bright sky #d8e4f0 | 3.41:1 | 5.17:1 | 8.15:1 |
| 0.6 | bright sky #d8e4f0 | 5.33:1 | 7.30:1 | 10.09:1 |
| 0.45 | bright sky #d8e4f0 | 7.68:1 | 9.54:1 | 11.79:1 |
| 0.45 | mid grey #808080 | 12.40:1 | 13.31:1 | 14.24:1 |

So 30% opacity stays at 7:1 or better on a bright wallpaper once `blur.brightness` is around 0.45. Colored text (syntax, links) sits lower than these white-text figures and needs its own check. `blur.brightness` is global, so the bar and panels darken too.

### Which apps can be clear with solid text

Hyprland's `opacity` rule multiplies the whole window, text included, so it can't give a clear background with solid text. Only an app that draws its own alpha background can. [T1, T2]

| App (demon) | Background-only transparency | How |
| --- | --- | --- |
| Ghostty + nvim | Yes | `stylix.opacity.terminal`; nvim `transparentBackground` is already on |
| Zen | Yes, browser chrome | `stylix.opacity.applications` feeds stylix's zen target (`opacityHex`). Web pages paint their own backgrounds |
| Noctalia | Yes | `background_opacity`, `transparency_mode = "glass"` |
| Discord (Vencord) | Yes, with work | Vencord `transparent = true`, launch with `--enable-transparent-visuals`, rgba backgrounds in quickCss. The window stops being resizable, which tiling doesn't need. [T3, T4] |
| GTK apps | Likely | rgba window backgrounds in `stylix.targets.gtk.extraCss`; not yet tested here |
| Qt apps (Dolphin) | Unverified | needs a translucency-aware Qt style |
| Obsidian | No | Its translucent window is macOS/Windows only; Linux needs a modified build. [T5] |
| Slack, ClickUp, T3 Code | No | Electron windows created opaque; whole-window fade only. T3 Code has an open issue for it. [T1] |
| JetBrains | No known route | whole-window fade only |

### Consequence

"Very transparent" lands on the terminal, browser chrome, Discord and the shell. The other apps either stay opaque or get a whole-window fade, which also fades their text, so mixing the two looks inconsistent. Overlapping floating windows show each other through the blur; tiled windows mostly show the wallpaper.

## Addendum 3 (2026-12-14): how other rices get consistent transparency

Asked whether every app needs its own patch. There is no single switch, but it's one switch per toolkit, not per app:

| Layer | What other rices use | Covers | Here |
| --- | --- | --- | --- |
| Colors | matugen or pywal templates per app [Q1, Q2] | every templated app | stylix does this |
| Terminals, editors | the app's own background opacity | each terminal | stylix `opacity.terminal` |
| Qt (KDE apps, Dolphin) | Kvantum or Darkly with translucent windows; end-4-based dots ship a `darklyrc` or Kvantum theme with alpha [Q2, Q3] | every Qt app on that style | stylix's Kvantum theme has `translucent_windows=false` |
| GTK3 | theme CSS with alpha window backgrounds (adw-gtk3 + CSS, or Breeze-Transparent) [Q4] | every GTK3 app | `stylix.targets.gtk.extraCss` |
| GTK4 / libadwaita | ignores themes, so a `gtk-4.0/gtk.css` override [Q1, Q4] | every libadwaita app | same extraCss, if stylix writes it to gtk-4.0 |
| Electron | needs the app's own `transparent` window: Vencord has it, T3 Code needed a patch; others fake it with a blurred wallpaper copy or a Hyprland opacity rule that fades text [Q2, T1] | per app | T3 patched; Discord via Vencord |

Kvantum enabled window translucency under Wayland from Qt 5.11, and won't make a window translucent if its stylesheet sets `background` [Q5]. So the consistent route here is two toolkit switches, Kvantum for Qt and GTK CSS for GTK, plus per-app work only for Electron.

## Addendum 4 (2026-12-14): Spotify stays solid

Spotify is CEF-based and creates its window opaque; spicetify only injects page CSS. Tested `--default-background-color=00000000` on demon: no transparency. The only Linux "transparent" spicetify themes use a compositor opacity rule, which fades text. Fake glass (a blurred `stylix.image` baked into spicetify CSS) would usually show the wrong wallpaper, since wpaperd rotates per-monitor folders. Left solid in stylix colors.

## Addendum 5 (2026-12-15): Steam

- **Colors:** the SDH-CssLoader Decky plugin we already run (`pkgs/by-name/decky/css-loader.nix`, 2.1.3) injects into the desktop client too: its `css_inject.py` targets `desktop`, `desktopchat`, `desktoppopup` and `desktopcontextmenu`, and Steam's debug port lists those windows. Themes load from `~/.local/share/decky/themes` (empty today), so a stylix-generated `theme.json` + CSS from home-manager fits there; whether the plugin accepts a read-only store symlink is unverified. Steam renames CSS classes on UI updates, so selectors decay. [S1]
- **Glass:** Steam runs under XWayland and its `steamwebhelper` has no transparency flag. Real per-pixel glass exists only through Millennium plus the STLT plugin, which adds `Composited|TransparentParentWindow` to Steam's window-creation flags; verified upstream on UI build 1794536281, the build running here. Millennium replaces Steam with `millennium-steam` (official Nix flake) and has had unstable packaging. Millennium's FAQ says it breaks no Steam policy; no Valve statement was found. [S2, S3, S4]
- **Decision:** colors only via CSS Loader is the cheap path; real glass would add a second injector alongside Decky. A Decky plugin setting the same window flags is unproven (the main window is created before Decky loads).
- **Tried and reverted (2026-12-15):** nixpkgs' `steamWithMillennium` (Millennium 3.6.3; the upstream flake is gone, and 3.7.0 for SteamRT3 has not landed) works here without Glass Dusk's `ubuntu12_64` hook workaround: on SteamRT3 the `steamrt64/libXtst.so.6` bootstrap loads the webhelper hook from the store, and `/nix` is mounted in both pressure-vessel containers. It lost on Decky: Millennium deletes `.cef-enable-remote-debugging` at every start, so Decky Loader and CSS Loader stop injecting, and every gaming host uses Decky. Steam stays stock until Millennium and Decky can coexist. [S5, S6]

## Addendum 6 (2026-12-15): Dolphin under Kvantum glass

Dolphin still reads flat: a dark toolbar band, a solid status pill, Places indistinguishable from the content, dim dates and section headers. Source reading of Kvantum, Dolphin and KIO found why each happens and what can change it. None of it is verified on screen yet.

- **Toolbar band.** Kvantum lowers opacity only while painting the window background; `CE_ToolBar` paints stylix's solid base01 `menubar-normal` element afterwards. Translucent themes turn that panel off (`frame=false`, `interior=false`) or ship translucent SVG elements; the latter stacks glass on glass. [D1, D2]
- **Status pill.** Dolphin's "Small" status bar paints a tooltip panel (solid); `ShowStatusBar=FullWidth` paints a status-bar panel Kvantum leaves unpainted. Kvantum's `[StatusBar]` section never applies to Dolphin. [D3]
- **Places panel.** KIO makes the Places viewport transparent and Qt paints `[Dock]` only for floating docks; `transparent_dolphin_view` touches the main view only. Kvantum has no hook to lift Places. The options are an app stylesheet on `KFilePlacesView` (unverified with Kvantum) or the Darkly style's `DolphinSidebarOpacity`, which leaves stylix's Kvantum pipeline. [D1, D4, D5]
- **Dim text.** Dolphin draws dates as 70% Text + 30% Base and KIO draws section headers as 60% WindowText + 40% Window, both bypassing Kvantum text shadows. Contrast comes from the backdrop: blur brightness 0.35 instead of 0.45 lifts dates to about 4.1:1 on a bright sky. [D3, D4]
- **Comment box.** Kvantum forces text editors opaque, so the info panel's comment field stays a solid field; base02 instead of base00 makes it a lighter one. [D1]
- **Dead keys.** Kvantum's `blurring`/`contrast`/`intensity`/`saturation` talk to KWin's blur protocol; Hyprland blurs every non-opaque window itself.

## Addendum 7 (2026-12-16): the special workspace over glass

Special-workspace windows are 0.3 glass, so with only `dim_special = 0.32` the regular workspace's windows show through them. `blur:special = true` was tried and rejected. Read against Hyprland 0.56.0's source (commit `36b2e0c`), that setup darkens three times: the `dim_special` rectangle, a full-monitor blur at `brightness` 0.35, and each special window's own blur of that frame (new_optimizations never apply on special). The glass under a special window lands near 8% of the original light, a dead near-black, while the rest of the screen becomes a heavy frost that cross-fades in. [H1]

- **Text is already legible.** Base05 on special glass over a white page is about 8.6:1 with today's dim. The problem is busy shapes showing through, not contrast.
- **Window rules can't lift glass apps.** The `opacity` rule multiplies the app's own alpha; only `force_rgbx` makes them opaque, and then premultiplied pixels render base00 × 0.3, darker than base00 rather than an elevated colour. [H1]
- **Targeting.** `match:workspace special:*` matches nothing (exact name compare); `s[true]` selects any special workspace, and rules re-evaluate when a window moves there. [H1]
- **Animation.** `specialWorkspace` alone also drives the exit; `specialWorkspaceIn`/`Out` split it so the exit can be short and accelerating, as end-4 does. [H1, H2]
- **Options considered.**
  - A deeper scrim (`dim_special` about 0.55) with special windows keeping their glass and gaining an accent rim.
  - A single-darkening frost (`blur:special` with `dim_special` about 0.15 and `no_blur` on special windows), which costs a full-monitor blur every damaged frame.
  - A solid sheet (`force_rgbx` plus `no_blur`), which reads as near-black rather than elevated.
- **Chosen: the scrim (2026-12-16).** The single-darkening frost was tried and still read as near-black behind the windows, hiding the workspace entirely; a 0.55 scrim keeps it visible but quiet, and an accent rim marks the glass layer.
- **Then: a lighter frost (2026-12-16).** `blur:special` with no scrim at all, so the blur's brightness is the only darkening; Hyprland shares blur size, passes and brightness between the frost and every window's glass, so this is the lightest frost short of raising them globally.
- **Other rices.** end-4 uses `dim_special` 0.2 without special blur; JaKooLit uses 0.8 with blur; pyprland styles per-app scratchpads. Hyprland 0.57 adds `blur:variant` glass/acrylic refraction, but hy3 pins 0.56 here. [H2, H3, H4]

## Sources

- [R1] daily.dev, "The State of Ricing in 2026" — https://daily.dev/posts/the-state-of-ricing-in-2026-nbjg7seqe
- [R2] MusaBase, "Best Hyprland Dotfiles 2026" — https://www.musabase.com/p/best-hyprland-dotfiles-for-linux.html
- [R3] DankMaterialShell — https://github.com/Ali-SZ/DankMaterialShell ; end-4/dots-hyprland — https://deepwiki.com/end-4/dots-hyprland
- [M1] Setproduct, "Material 3 Expressive guide" — https://www.setproduct.com/blog/material-3-expressive-guide
- [M2] Supercharge, "Material 3 Expressive" — https://supercharge.design/blog/material-3-expressive
- [M3] AppMama, "Material 3 Expressive in Compose" — https://appmama.app/blog/material-3-expressive
- [B1] Gleam Studio, "Neo Brutalism web design" — https://www.gleamstudio.design/blog-post/neo-brutalism
- [B2] stellae.design, "Neobrutalism in UI design" — https://www.stellae.design/learn/neobrutalism-ui-design
- [B3] Marc Friedman, "Neo Brutalism guide" — https://www.marcfriedmanportfolio.com/blog/neo-brutalism-design-guide/
- [I1] dominikmartn/nothing-design-skill — https://github.com/dominikmartn/nothing-design-skill
- [I2] awesome-design-md issue #363 (Nothing OS DESIGN.md) — https://github.com/VoltAgent/awesome-design-md/issues/363
- [H1] Hyprland config options — https://wiki.hypr.land/configuring/core/config-options/
- [H2] Hyprland 0.45 release (shadow `sharp`) — https://hypr.land/news/update45/
- [G1] Apple, "Meet Liquid Glass" (WWDC25) — https://developer.apple.com/videos/play/wwdc2025/219/
- [G2] Create with Swift, "Liquid Glass: hierarchy, harmony and consistency" — https://www.createwithswift.com/liquid-glass-redefining-design-through-hierarchy-harmony-and-consistency/
- [G3] Apple, "Get to know the new design system" (WWDC25) — https://developer.apple.com/videos/play/wwdc2025/356/
- [G4] MacRumors, "How Liquid Glass is changing in iOS 27" — https://www.macrumors.com/2026/06/10/how-liquid-glass-is-changing-in-ios-27/
- [G5] Wikipedia, "Liquid Glass" — https://en.wikipedia.org/wiki/Liquid_Glass
- [G6] iDrop News, "iOS 27 & macOS Golden Gate fix Liquid Glass" — https://www.idropnews.com/news/apple-fixes-liquid-glass-ios-27-macos-golden-gate/265049/
- [T1] t3code issue #51446, "Support translucent desktop backgrounds without fading text" — https://github.com/pingdotgg/t3code/issues/51446
- [T2] Hyprland window rules (`opacity` is a multiplier) — https://wiki.hypr.land/0.52.0/configuring/window-rules/
- [T3] Vencord `Settings.ts` (`transparent`) — https://github.com/Vendicated/Vencord/blob/main/src/api/Settings.ts
- [T4] real-transparent-discord (Linux flag + quickCss) — https://github.com/cm0258/real-transparent-discord
- [T5] obsidian-translucent (stock Linux window is opaque) — https://github.com/mij001/obsidian-translucent
- [Q1] end-4/dots-hyprland discussion #1286 (matugen GTK templates, adw-gtk3, gtk-4.0 css) — https://github.com/end-4/dots-hyprland/discussions/1286
- [Q2] TNFX-Dotfiles (end-4 + darklyrc for Qt transparency, fake blur for Steam/Spotify) — https://github.com/TNFX1/TNFX-Dotfiles
- [Q3] DeepWiki, end-4 application theming (Kvantum with transparency) — https://deepwiki.com/end-4/dots-hyprland/5.2-application-theming
- [Q4] breeze-transparent (Qt style + GTK theme, libadwaita ignores themes) — https://github.com/alexankitty/breeze-transparent
- [Q5] Kvantum INSTALL.md and changelog (Wayland translucency, stylesheet limit) — https://github.com/tsujan/Kvantum/blob/master/Kvantum/INSTALL.md
- [S1] SDH-CssLoader `css_inject.py` (pinned 2.1.3 in pkgs/by-name/decky/css-loader.nix) — read locally
- [S2] STLT (Millennium plugin, transparent Steam windows) — https://github.com/NJMRgit/STLT
- [S3] Millennium install docs (Nix flake) — https://github.com/SteamClientHomebrew/steambrew.app/blob/main/apps/docs/src/users/getting-started/installation.md ; FAQ — https://docs.steambrew.app/users/getting-started/faq
- [S4] Millennium issue #551 (packaging instability) — https://github.com/SteamClientHomebrew/Millennium/issues/551
- [S5] Millennium issue #591 (deletes `.cef-enable-remote-debugging`, breaks Decky) — https://github.com/SteamClientHomebrew/Millennium/issues/591 ; `src/system/health_check.cc` at v3.6.3
- [S6] Glass Dusk v2.0.12 (`skin.json`, `css/root.css`, README "Linux") — https://github.com/Yareli0i/glass-dusk/tree/v2.0.12
- [P1] Modus themes colour theory (why not every color can be 7:1) — https://protesilaos.com/codelog/2022-04-21-modus-themes-colour-theory/
- [D1] Kvantum Theme-Config doc and style source (`eventFiltering.cpp`, `Kvantum.cpp`, `polishing.cpp`) — https://github.com/tsujan/Kvantum/blob/master/Kvantum/doc/Theme-Config ; https://github.com/tsujan/Kvantum/tree/master/Kvantum/style
- [D2] Translucent Kvantum themes (KvMojave, KvRoughGlass; WhiteSur, Orchis, Utterly-Round kvconfigs) — https://github.com/tsujan/Kvantum/tree/master/Kvantum/themes/kvthemes ; https://github.com/vinceliuice/WhiteSur-kde ; https://github.com/HimDek/Utterly-Round-Plasma-Style
- [D3] Dolphin source (status bar, `kstandarditemlistwidget.cpp`) — https://invent.kde.org/system/dolphin
- [D4] KIO `kfileplacesview.cpp`, `kurlnavigator.cpp` — https://invent.kde.org/frameworks/kio
- [D5] Darkly style (`darkly.kcfg`) — https://github.com/Bali10050/Darkly
- [H1] Hyprland 0.56.0 source at `36b2e0c` (`src/render/Renderer.cpp`, `src/output/Monitor.cpp`, `src/render/OpenGL.cpp`, `blurFinish.glsl`, `src/desktop/Workspace.cpp`, `src/config/shared/animation/AnimationTree.cpp`) — https://github.com/hyprwm/Hyprland/tree/36b2e0c
- [H2] end-4 dots-hyprland (`general.lua`, `rules.lua`) — https://github.com/end-4/dots-hyprland
- [H3] JaKooLit Hyprland-Dots `UserDecorations.conf` — https://github.com/JaKooLit/Hyprland-Dots
- [H4] pyprland scratchpads — https://github.com/hyprland-community/pyprland/blob/main/site/scratchpads.md
