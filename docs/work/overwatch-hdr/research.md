# Overwatch HDR without Hyprland compositing every frame

Researched 2026-12-16 on demon (RTX 5090, NVIDIA 620.73.04, Hyprland 0.56.0,
proton-cachyos 11.0.20261015, native winewayland, `DXVK_HDR=1`).

## The problem

With in-game HDR on, Overwatch presents scRGB (FP16, linear, BT.709 primaries).
Hyprland blocks direct scanout of scRGB unconditionally
(`src/output/Monitor.cpp:2089`, `// block scRGB`; `hyprctl monitors` shows
DP-3 `directScanoutBlockedBy: CM`), so it composites every 4K frame at 240 Hz.
Measured in game: GPU 98% busy at 260 W, Overwatch 20–48% SM, Hyprland 50–80%.
The shader math is small (about 0.4 TFLOP/s); the cost is Hyprland's turn on
the graphics engine, which NVIDIA time-slices between processes. Hyprland
already holds a high-priority EGL context (its log: "Got a high priority context").

October's dead ends: `VK_hdr_layer` crashes (winewayland already creates the CM
surface); gamescope passes scRGB through or costs ~80 fps with
`--force-composition`. See memory note on the VRR/HDR session.

## Findings (source read from fresh clones)

- **DXVK dxgi** (used by vkd3d-proton), `src/dxgi/dxgi_swapchain.cpp:1009`
  `ValidateColorSpaceSupport`: an `R16G16B16A16_FLOAT` swapchain only accepts
  `G10_NONE_P709` (scRGB); `enableHDR` only gates HDR10 on 10-bit formats. The
  game's back-buffer format decides scRGB vs HDR10; no config key changes it.
- **vkd3d-proton** f5210c1, `libs/vkd3d/swapchain.c`: `convert_color_space`
  maps G10 → `EXTENDED_SRGB_LINEAR` with no conversion; the present blit
  `shaders/fs_swapchain_fullscreen.frag` is a plain copy. No `VKD3D_CONFIG` flag.
  DXVK 2.5.3's HDR10↔scRGB auto-conversion (PR #4609) is d3d11-presenter only
  (inferred from the PR, not checked in code).
- **winewayland** (wine-cachyos 11.0, `dlls/winewayland.drv/vulkan.c:143-185`):
  scRGB → `create_windows_scrgb`, HDR10 → `create_windows_bt2100`, both
  pass-through. Hyprland 0.56 advertises `WINDOWS_BT2100`, so an HDR10
  swapchain arrives as PQ/BT.2020, which its scanout check allows.
- **Hyprland upstream**: v0.57.2 still blocks scRGB; main 33f1da9 (2026-11-30)
  widened it to every linear transfer function. aquamarine has no KMS color
  pipeline code. NVIDIA 610.43.02+ supports the DRM per-plane color pipeline
  ([Phoronix](https://www.phoronix.com/news/NVIDIA-610.43.02-Linux-Driver)),
  so the hardware path exists but Hyprland doesn't use it.
- **KWin** scans out scRGB through KMS color pipelines, but Plasma 6.8 disabled
  them by default (`KWIN_DRM_USE_COLOR_PIPELINE`, KDE bugs 499103, 525839), and on
  NVIDIA only with a single plane, so the cursor must be hidden (bug 526998).
- Unverified: whether Overwatch would ever choose HDR10 itself. DXGI always
  reports FP16 + G10 as supported, so it can't be pushed there from outside.

## Options

1. **Patch vkd3d-proton's present blit to encode PQ** (overlay on
   proton-cachyos's vkd3d): for a G10 swapchain, select `A2B10G10R10_UNORM` +
   `HDR10_ST2084` in `dxgi_vk_swap_chain_select_format` and apply ×80 nits,
   BT.709→BT.2020 and the ST2084 curve in `fs_swapchain_fullscreen.frag`. The
   blit already runs, so the conversion costs almost nothing, and Hyprland can
   scan out. Risks: slight 10-bit banding, HDR metadata, a modified d3d12.dll
   under anti-cheat (Proton already replaces it, so likely fine).
2. **KWin with `KWIN_DRM_USE_COLOR_PIPELINE=1`** as a test of KMS scanout on this
   GPU. Known colour bugs; cursor breaks scanout.
3. **Color-pipeline scanout in aquamarine/Hyprland**: the upstream fix, weeks
   of work against a block upstream just tightened.
4. **Cheaper composite on Hyprland** while scRGB stays: `render:use_fp16 = 0`
   (one pass instead of two on HDR monitors, `CMonitor::useFP16`) and
   `render:new_render_scheduling = 1`. Measured below; `use_fp16 = 0` adopted for the pass it saves, though play showed no reliable gain.

## Live test (in game, 17 s per phase)

| Phase | Hyprland | Overwatch | GPU busy | Power |
|---|---|---|---|---|
| defaults | 56% | 30% | 97% | 251 W |
| `use_fp16 = 0` | 13% | 49% | 76% | 353 W |
| `new_render_scheduling = 1` | 24% | 39% | 81% | 350 W |
| both | 17% | 52% | 78% | 343 W |

The game held its 240 fps cap in every phase, so the gain is headroom, not fps
in that scene. Watch for banding in gradients on DP-2/DP-3.

Rerun in a live match with the frame cap raised (fps read from three captures
of the in-game counter per phase, 20 s each):

| Phase | FPS | Hyprland | Overwatch |
|---|---|---|---|
| defaults | 316, 312, 319 | 20% | 66% |
| `use_fp16 = 0` | 295, 293, 271 | 18% | 73% |
| `new_render_scheduling = 1` | 298, 259, 267 | 15% | 72% |
| both | 290, 312, 295 | 18% | 72% |

A second match run (GPU only, no captures, 20 s each, reverse order) gave
Hyprland 17% (both), 23% (scheduling), 17% (`use_fp16 = 0`), 14% (defaults),
with the GPU 97–98% busy at ~393 W throughout.

In the match Hyprland stayed at 14–23% in every phase, and the fps differences
follow the scene, not the setting. The first test's 56% → 13% didn't reproduce.

Alternating run in a match (30 s each, idle seconds counted as 0%):

| Phase | Hyprland | Overwatch | GPU busy | Power |
|---|---|---|---|---|
| A1 defaults | 10.4% | 63% | 95% | 415 W |
| B1 `use_fp16 = 0` | 4.7% | 70% | 87% | 403 W |
| A2 defaults | 8.2% | 61% | 94% | 404 W |
| B2 `use_fp16 = 0` | 11.2% | 68% | 98% | 419 W |
| A3 defaults | 9.0% | 65% | 97% | 420 W |
| B3 `use_fp16 = 0` | 7.6% | 62% | 96% | 412 W |

Means: defaults 9.2%, `use_fp16 = 0` 7.8%, and the ranges overlap (B2 is the
highest phase), so no reliable gain in play. Hyprland's whole share in a match
is about 9% of GPU time.

## Decision

The vkd3d-proton PQ patch is not being done; Overwatch stays composited (scRGB)
with `render:use_fp16 = 0`.
