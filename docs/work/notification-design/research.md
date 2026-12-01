# Noctalia notification toasts: what good looks like

Researched on 2026-11-30, after a test toast on demon (DP-3) read as weak: it blended into the editor behind it, the app name was faint, and the system info icon clashed with the Catppuccin palette. This note covers how platforms and Linux notification daemons design toasts, and which of the proposed changes Noctalia 5.6.0 can actually make.

## What Noctalia 5.6.0 can do

Read from the package source (`src/shell/notification/notification_toast.cpp`, `example.toml`) and `~/.config/noctalia`.

| Proposed change | Noctalia | Evidence |
| --- | --- | --- |
| Card that stands out from windows | Partly. The toast is opaque (`background_opacity = 1.0`), but its fill is `mSurface = #1e1e2e`, the same color as the terminal and editor backgrounds. Changing `mSurface` recolors every panel. | `palettes/stylix.json`; toast fill at `:2989` |
| Stronger border | Yes: `border_color` (a theme role or hex) and `border_width` | `example.toml` `[notification]` |
| Red edge on critical | Built in: an `Error`-colored border, at least the emphasized width | `:129-149` |
| Countdown bar | Built in, colored by urgency, with `show_progress_bar` to turn it off. It sits at the top edge, and config can't move it. | `:343-359`, `:417-424` |
| Pause on hover | Built in | `:614-660` |
| Drop shadow | No. The toast code draws none, and `shell.shadow` doesn't apply to toasts. | no `shadow` in `src/shell/notification/` |
| Tinted icons | `colorize_icons = true` tints app icons. Content images keep their own colors. | `example.toml` |
| App name above the title | No. The layout is fixed; only `show_app_name` toggles it. | `:479-491` |

## Platform guidance

- **Header line:** Android puts the app icon, app name and timestamp in a small header above the title. Windows shows the app name and icon in an attribution row at the top. KDE does the same. Apple drops the app name when a title exists and shows a large app icon instead. [P10, P3, P8, P1]
- **Title first:** the title is the most prominent element and should make sense on its own (GNOME). Android caps titles at about 30 characters and says not to repeat the app name in them. [P6, P10]
- **Icons:** Android tints only the small app-identity glyph and keeps the large icon for people or content, never branding. Apple and Windows show full-color app icons. For a single image, freedesktop's priority is `image-data`, then `image-path`, then `app_icon`. [P10, P1, P3, F3]
- **Actions:** GNOME allows up to 3, Android 3 when expanded, Apple 4, Windows 5. Carbon keeps toasts with actions on screen. [P6, P10, P1, P3, U3]

## Urgency and timing

- **Critical stays:** the freedesktop spec says "Critical notifications should not automatically expire". dunst, swaync, KDE and Carbon all follow it. [F1, R2, R4, P9, U3]
- **Timeouts vary:** AGS 3 s, KDE 5 s, Spectrum at least 6 s plus 1 s per extra 120 words, dunst and swaync 10 s. KDE dropped its reading-speed formula as inaccurate. [R8, P9, A4, R2, R4, P7]
- **Hover pauses** the timer in KDE, Quickshell configs and Noctalia. [P9, R9]
- **Errors don't belong in a toast:** in an NN/g study a user waited about 5 minutes because an error faded after 5 s. [U1]
- **A history panel** is what lets an auto-dismissing toast meet WCAG 2.2.1, since the same information stays available elsewhere. [A2, P5]

## Accessibility

- **Small text needs 4.5:1.** On Mocha `base00`, `overlay0` measures 3.36:1 and `overlay1` 4.44:1, so both fail; `subtext0` (#a6adc8) measures 7.37:1. These ratios were computed from the palette, not taken from a source. [A1, C1]
- **Color can't be the only urgency cue.** Pair the red with an icon or a thicker border, which Noctalia's thicker critical border already provides. [A6]
- **Reduced motion:** motion triggered by interaction must be possible to turn off. Freeze the countdown animation when reduced motion is on. [A7]

## How Linux daemons style it

| | Background | Urgency cue | Timeout (low/normal/critical) | Width |
| --- | --- | --- | --- | --- |
| mako | opaque, 2 px border | `[urgency=…]` criteria | none by default | 300 |
| dunst | opaque, colored per urgency | background + frame | 10 / 10 / 0 s | 300 |
| swaync | 80% opacity, no popup shadow | `.critical` class | 5 / 10 / 0 s | 500 |
| Noctalia | 97% opacity | red border, min 3 px | countdown bar | 360 |

Sources: [R1, R2, R3, R4, R5]. Catppuccin's Mocha themes for dunst and mako keep one background and text color for every urgency and change only the border: blue for normal, peach for critical. [R6, R7]

## Judgement

- **Opaque card:** supported [U4, R5]. The real gap on demon is that the toast's fill matches the editor background, not transparency. **Shadow:** no source calls for one (swaync turns it off), and Noctalia can't draw one on toasts. It's a taste call, and it needs a Noctalia patch.
- **App name and time above the title:** supported by Android, Windows and KDE [P10, P3, P8]. Noctalia's layout is fixed, so this needs a patch too. Within config, the cheap fix is the app-name color: it uses `OnSurfaceVariant`, which `visuals.nix` already raises to the muted tone at 7.37:1. The faintness in the screenshot comes from the small size, not the color.
- **Urgency accent:** supported [U3, R6, R7], and already built in for critical. A colored `border_color` (for example `primary`) gives normal toasts an edge without a patch.
- **Countdown bar, none on critical:** supported [P7, R5], and already built in.
- **Tinted icons:** partly contradicted. Tint the app-identity glyph and keep content images in full color [P10, F3], which matches what `colorize_icons` does.

## Sources

- [P1] [Apple HIG: Notifications](https://developer.apple.com/tutorials/data/design/human-interface-guidelines/notifications.json)
- [P3] [Windows app notification content](https://learn.microsoft.com/en-us/windows/apps/develop/notifications/app-notifications/app-notifications-content)
- [P5] [Windows toast UX guidance](https://learn.microsoft.com/en-us/windows/apps/design/shell/tiles-and-notifications/toast-ux-guidance)
- [P6] [GNOME HIG: Notifications](https://developer.gnome.org/hig/patterns/feedback/notifications.html)
- [P7] [Next-generation Plasma notifications](https://blog.broulik.de/2019/05/next-generation-plasma-notifications/)
- [P8] [KDE community: Plasma/Notifications](https://community.kde.org/Plasma/Notifications)
- [P9] [KDE bug 411314](https://bugs.kde.org/show_bug.cgi?id=411314)
- [P10] [Android notification design](https://developer.android.com/design/ui/mobile/guides/home-screen/notifications)
- [F1] [freedesktop: urgency levels](https://specifications.freedesktop.org/notification/latest/urgency-levels.html)
- [F3] [freedesktop: icons and images](https://specifications.freedesktop.org/notification/latest/icons-and-images.html)
- [A1] [WCAG 2.2: Contrast (Minimum)](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html)
- [A2] [WCAG 2.2: Timing Adjustable](https://www.w3.org/WAI/WCAG22/Understanding/timing-adjustable.html)
- [A4] [Spectrum toast](https://opensource.adobe.com/spectrum-web-components/components/toast/)
- [A6] [WCAG 2.2: Use of Color](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html)
- [A7] [WCAG 2.2: Animation from Interactions](https://www.w3.org/WAI/WCAG22/Understanding/animation-from-interactions.html)
- [U1] [NN/g: Indicators, validations, notifications](https://www.nngroup.com/articles/indicators-validations-notifications/)
- [U3] [Carbon: Notification pattern](https://carbondesignsystem.com/patterns/notification-pattern/)
- [U4] [NN/g: Glassmorphism](https://www.nngroup.com/articles/glassmorphism/)
- [R1] [mako(5)](https://raw.githubusercontent.com/emersion/mako/master/doc/mako.5.scd)
- [R2] [dunstrc defaults](https://raw.githubusercontent.com/dunst-project/dunst/master/dunstrc)
- [R3] [swaync style.scss](https://raw.githubusercontent.com/ErikReider/SwayNotificationCenter/main/data/style/style.scss)
- [R4] [swaync(5)](https://raw.githubusercontent.com/ErikReider/SwayNotificationCenter/main/man/swaync.5.scd)
- [R5] [Noctalia: Notifications](https://docs.noctalia.dev/noctalia/services/notifications/)
- [R6] [Catppuccin dunst Mocha](https://raw.githubusercontent.com/catppuccin/dunst/main/themes/mocha.conf)
- [R7] [Catppuccin mako Mocha](https://raw.githubusercontent.com/catppuccin/mako/main/themes/catppuccin-mocha/catppuccin-mocha-blue)
- [R8] [AGS notifications service](https://aylur.github.io/ags-docs/services/notifications/)
- [R9] [quickspace PR #51](https://github.com/mikelward/quickspace/pull/51)
- [C1] [Catppuccin palette](https://raw.githubusercontent.com/catppuccin/palette/main/palette.json)
