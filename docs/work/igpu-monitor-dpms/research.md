# iGPU monitor stays black after DPMS off/on

Question: why does demon's XENEON EDGE (HDMI-A-3, the bottom monitor) stay black after
`session-dpms off` then `on` while the three NVIDIA monitors come back, and what can fix it?
Read from source: aquamarine `9b5f14d` (our pin, through hy3 `hl0.56.0.1` → Hyprland `36b2e0c`)
and aquamarine `main` at `2148de7`; evidence from demon's Hyprland log, 2026-12-27.

## Setup

- NVIDIA (`card1`) is the primary GPU and renders everything. HDMI-A-3 is the only output on the
  Ryzen iGPU (`card2`, amdgpu, motherboard HDMI). Every frame is rendered on NVIDIA into a
  "multigpu" swapchain, then blitted on the iGPU by aquamarine's secondary renderer.
- `dpms off/on` reaches Hyprland through `session-dpms` (`hyprctl dispatch dpms`). On demon the
  callers are the Home Assistant "Displays off/on" buttons (`home/common/optional/services/hass-agent.nix`)
  and `after_sleep_cmd`; demon's hypridle has no DPMS listener.

## Findings

- **It happens on every cycle.** This Hyprland session ran `dpms off/on` twice; both times
  HDMI-A-3 logged `failed to start a render pass for output HDMI-A-3, no RBO could be obtained`
  on every frame (33k lines in total), and Hyprland still reported it `dpms=true`. The first time,
  only a physical disconnect/reconnect of the monitor (`Connector HDMI-A-3 disconnected` →
  `connected`) brought it back, by destroying and re-creating the monitor.
- **`dpms off` tears down the iGPU side.** Since aquamarine `b2f6c1a` (2026-02-12, #239, "keep
  secondary renderers alive only when they're needed"), `updateSecondaryRendererState()`
  (`src/backend/drm/DRM.cpp:683-724`) frees a secondary GPU's renderer once none of its outputs
  are enabled. Log: `drm: Deinitializing secondary renderer on /dev/dri/card2, no enabled outputs`.
  On the way it calls `releaseMgpuResources()` (`DRM.cpp:1943-1952`), which reconfigures the
  output's NVIDIA swapchain to `length = 0`: buffers dropped, options (size, format,
  `multigpu = true`) kept. Log: `Swapchain: Clearing`.
- **`dpms on` reallocates those buffers without the multigpu flag.** Hyprland asks for the same
  size and format at length 3, so `CSwapchain::reconfigure()` takes the `resize()` path
  (`src/allocator/Swapchain.cpp:37-47`, log `Swapchain: Resized a … swapchain to length 3`).
  `resize()` (`Swapchain.cpp:97-118`) builds `SAllocatorBufferParams` from size, format, scanout
  and cursor only, so `.multigpu` falls back to `false`.
- **Without the flag, GBM allocates a buffer the blit can't use.** In `GBM.cpp:110-176` a
  non-multigpu scanout buffer is clipped to the iGPU's renderable modifiers, nothing survives, and
  it falls to `GBM: Using modifier-less allocation` with modifier `INVALID`. At boot the same
  swapchain logged `GBM: Buffer is marked as multigpu, forcing linear` and got a usable
  `BLOCK_LINEAR_2D` buffer. Hyprland can't build a framebuffer on the new buffer
  (`rbo: glCheckFramebufferStatus failed`), so it never renders a frame for HDMI-A-3.
- **Not the cause:** `EGL_BAD_MATCH … createImageFromDmaBufs failed` in the blit shows at boot
  too, where the output works (aquamarine falls back to an intermediate buffer). The kernel's
  `nvidia-drm … Flip event timeout on head 2` at the same moment is on an NVIDIA head, and those
  outputs recovered.
- **Upstream fixed it.** aquamarine `639ee4c` (2026-08-15, #356, "swapchain: preserve multigpu
  flag in resize()") adds `.multigpu = options.multigpu` to that one call; its message describes
  this exact drop. It's in aquamarine v0.15.0 onward. Our pin `9b5f14d` (2026-07-18) predates it.
  hy3 `hl0.57.0` pins Hyprland `0aa6745` (0.57.0) with aquamarine `52ea11f`, which contains it.
- **Others hit the same thing.** aquamarine#324 (open) has an RTX 3090 + Raphael iGPU desktop
  posting our log line for line on aquamarine 0.14.0. There, `hyprctl reload` didn't recover it,
  and leaving the iGPU monitor out of DPMS avoided it. No Hyprland commit after `36b2e0c` touches
  this path, so the fix has to come from aquamarine.

## Fix options

| Option | What it does | Cost |
|---|---|---|
| Backport `639ee4c` | Overlay in `overlays/flake-update-workarounds/`: `hyprland.override { aquamarine = <pinned aquamarine> + patch; }` (the Hyprland package takes `aquamarine` as an argument). Drops on the next hy3 bump. | Hyprland and aquamarine build locally instead of coming from hyprland.cachix. hy3 is unchanged (a `.cpp`-only change, no ABI change). |
| Bump hy3 to `hl0.57.0` | Moves to Hyprland 0.57.0, whose aquamarine has the fix. | A Hyprland minor release: config/plugin breakage not yet checked. The `hyprland-use-binary-wrapper` workaround needs rechecking. |
| Keep HDMI-A-3 out of DPMS | `session-dpms` turns off the NVIDIA outputs by name (`hyprctl dispatch dpms off DP-2` …) and leaves HDMI-A-3 on, so `card2` always has an enabled output and nothing gets freed. | The Edge stays lit when the others sleep. Monitor names leak into a shared script, or into a per-host option. |

**Recovery without a hotplug, untested:** forcing a full swapchain reconfigure (a different mode
or scale on HDMI-A-3, then back) should take the `fullReconfigure()` path, which passes
`multigpu` correctly. Not tried, since demon changes go through Nix.

## Sources

- aquamarine `639ee4c`, swapchain multigpu fix: https://github.com/hyprwm/aquamarine/commit/639ee4cdc1a44a05de4e50a9067f4b8a4f210666
- aquamarine#356, the merged fix PR: https://github.com/hyprwm/aquamarine/pull/356
- aquamarine#324, the same failure on NVIDIA + AMD iGPU: https://github.com/hyprwm/aquamarine/issues/324
- aquamarine `b2f6c1a`, secondary renderer teardown (#239): https://github.com/hyprwm/aquamarine/pull/239
- hy3 `hl0.57.0` tag: https://github.com/outfoxxed/hy3/tree/hl0.57.0
- Hyprland log: `$XDG_RUNTIME_DIR/hypr/36b2e0cf…/hyprland.log`, lines 8347482–8668353 (first
  cycle and hotplug recovery) and 25561081–25561933 (second cycle)
