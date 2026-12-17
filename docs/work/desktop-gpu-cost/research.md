# What Hyprland costs the GPU on demon

Measured 2026-12-16 on demon (RTX 5090, NVIDIA 620.73.04, Hyprland 0.56.0):
DP-2 4K@144, DP-3 4K@240, HDMI-A-1 4K@120 (scale 1.2), three translucent
terminals (`background-opacity = 0.3`) and chat apps open. Hyprland's share is
`nvidia-smi pmon` SM % for its PID, sampled once a second for 30 s.

## Why it mattered

In VR, SteamVR dropped 15–17% of Beat Saber's frames although the game needed
4.9 ms of an 11.1 ms frame. NVIDIA gives SteamVR's compositor no priority over
other GPU clients, so the desktop compositor's work made it miss frames.

| Test (in VR, 12–15 s each) | Hyprland GPU | SteamVR dropped frames |
|---|---|---|
| Normal desktop, blur on | 64–73% | 15–17.5% |
| Blur off | 50% | 9.4% |
| All three monitors on empty workspaces | ~0% | 0.15% |
| Game isolation fully off (control) | — | 17% |

Game isolation, the cache split, Beat Saber's launch options and the package
set were ruled out the same way; only the desktop's rendering moved the drops.

## Desktop alone (no VR)

| | Hyprland GPU | GPU total |
|---|---|---|
| Blur on (`passes = 4`, `size = 10`) | avg 77%, max 93% | avg 91%, max 98% |
| Blur off | avg 35%, max 60% | avg 59%, max 86% |

Moving the mouse between windows took the GPU to 99% with blur on.

## The cursor

Moving the mouse between windows still took Hyprland to 70–90% with blur off.
Shadows, the shadow focus fade and animations made no difference; the cursor
mode did (8 s each, mouse moving):

| `cursor:no_hardware_cursors` | Hyprland GPU |
|---|---|
| 2, auto (the default) | avg 84%, max 90% |
| 0, hardware | avg 51%, max 89% |
| 1, software | avg 71%, max 92% |

Auto behaved like the software cursor on this NVIDIA setup, so every mouse
move re-rendered the area under it at up to 240 Hz. Hyprland's log gave no
reason for its choice. The retest below overturned this reading.

Retest the same day, with the Claude Code window off screen (see below) and
blur off (8 s each):

| `cursor:no_hardware_cursors` | Hyprland GPU | GPU total |
|---|---|---|
| 2, auto | avg 20%, max 54% | avg 35%, max 77% |
| 0, hardware | avg 32%, max 67% | avg 34%, max 80% |
| 1, software | avg 67%, max 90% | avg 88%, max 92% |

Auto now matched hardware, so the first run's auto result was most likely
inflated by the Claude Code redraws, not by a software cursor. Only software
mode is clearly expensive.

Auto's rule (`CMonitor::shouldUseSoftwareCursors`, `src/output/Monitor.cpp`):
software only on NVIDIA with a second GPU or VRR active on any monitor; an
actively tearing window or `cursor:invisible` forces it in every mode. demon
has one DRM card (NVIDIA), `misc:vrr = 0` and `allow_tearing = 0`, so auto
picks the hardware cursor there, and the cursor mode stays at Hyprland's
default.

## Opaque windows

Hyprland skips drawing behind a surface only where the client declares it
opaque (`CSurfacePassElement::opaqueRegion`, `src/render/pass/SurfacePassElement.cpp`);
its `opaque` window rule doesn't do that, so the test needed a rebuild with stylix
`glass = 1.0` and reloaded terminals. Same procedure as the cursor retest
(mouse moving over DP-3, Claude Code off screen):

| Opacity | Hyprland GPU | GPU total |
|---|---|---|
| 0.9 (cursor retest, hardware/auto) | avg 20–32%, max 54–67% | avg 34–35%, max 77–80% |
| 1.0 (15 s) | avg 18%, max 63% | avg 17%, max 84% |

Opaque windows halved the GPU total: Hyprland no longer redraws the wallpaper
under each window that changes.

## The window under the cursor

With the hardware cursor, moving the mouse over DP-3 still took the GPU to
~100% (Hyprland 63–89%), but over an empty workspace it stayed low, and DP-3 at
144 Hz instead of 240 made no difference. DP-3 held this Claude Code session,
full-screen in ghostty. Claude Code asks the terminal for every mouse movement
(mouse mode `full`, tmux reports it as `mouse_all_flag=1`), so each movement
redrew its interface, ghostty re-rendered the near-4K window, and Hyprland
composited it in HDR. nvim panes only ask for clicks (`mouse_button_flag`).

Claude Code's mouse mode (`.claude-wrapped`): `CLAUDE_CODE_DISABLE_MOUSE=1` →
`off`, `CLAUDE_CODE_DISABLE_MOUSE_CLICKS=1` → `scroll` (wheel only), else
`full`. `scroll` stopped the redraws (confirmed by feel), but Claude Code only
copies text natively in `full`, so it stays `full`: the cost is accepted, and
long sessions move to t3code. ghostty's `mouse-reporting = false` would also
stop it, but for every app.

## Background apps while gaming

Sampled 30 s with Overwatch fullscreen on DP-3 (SM %, idle seconds as 0):
steamwebhelper 5.9% (max 27%), Xwayland 5.6% (max 19%), ghostty 2.1% (btop on
HDMI-A-1), noctalia 0.5%, Hyprland 6.9%. The Steam and Friends List windows sat
behind the game; they're X11, never learn they're covered, and keep rendering.
The Steam client has no native Wayland mode (steam-for-linux #8020). Turning off
"GPU accelerated rendering in web views" would move that to the CPU; left as is.

## Special workspace

Opened on DP-2 with Overwatch unfocused on DP-3 (15 s each, idle seconds as 0):
hidden Hyprland 4.2% (max 11%), shown 4.0% (max 22%), GPU total 29% both. With
blur off, the shown special workspace costs nothing measurable. A toggling
phase (every 1.5 s) recorded no Hyprland samples at all, which can't be right,
so the slide animation's cost is unmeasured.

## Why blur cost so much

From Hyprland 0.56's own option descriptions (`src/config/values/ConfigValues.cpp`):
`passes` defaults to 1 and `size` to 8; demon used 4 and 10. `new_optimizations`
caches the blurred wallpaper, and `xray` only changes what *floating* windows
blur. Tiled windows already blur just the cached wallpaper, so the cost came
from redrawing blurred regions on every change of large translucent windows,
on three 4K monitors at up to 240 Hz.

`opengl:nvidia_anti_flicker` only adds a `glFinish()` when explicit sync is
unsupported (`src/render/GLRenderer.cpp`), which it is not on NVIDIA 620.

## What others report

- Cutting `passes` to 1–2 or turning blur off is the common fix; damage
  tracking must stay on ([Hyprland #4747](https://github.com/hyprwm/Hyprland/discussions/4747)).
- A blurred full-screen bar layer doubled Hyprland's GPU use; `xray` on the
  layer fixed it ([Omarchy #18166](https://github.com/omacom/omarchy/issues/18166)).
  demon's Noctalia bar already has `xray on`.
- With several monitors at mismatched refresh rates, NVIDIA GPUs can stay in
  their highest power state ([NVIDIA forum](https://forums.developer.nvidia.com/t/gpu-is-stuck-to-maximun-power-state-at-idle-when-using-multiple-monitors/310924)).

## Decision and open levers

Blur is off (`personal/visuals.nix`), windows are opaque (stylix glass 1.0),
and the cursor mode stays auto (it picks hardware on demon). Claude Code keeps its
full mouse mode for native copy. Shadows and animations measured as no cost.
Rejected: SDR on DP-2/DP-3 (HDR is needed), 60 Hz desktop monitors during VR
and emptying the desktop during VR (both cost too much of the desktop in VR).
