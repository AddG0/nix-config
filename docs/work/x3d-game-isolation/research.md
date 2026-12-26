# X3D game isolation: research on sizing, prior art, IO, cache and audio

Prompted by Cyberpunk 2077 audio dropouts on demon (2026-12-25). Facts come
first in each section, marked **[local]** when measured on demon. Judgement
sits under its own heading. Decision record: [ADR 0027](../../adr/0027-a-running-game-owns-v-cache-cores-sized-to-its-load.md).

## 1. The resizer oscillates

**[local]** Over one hour of Cyberpunk the watcher ran ~460
`x3d-game-isolate split` calls, about one per 5 s decision window
(`sizeWindow`). The game's set reached 4 and 8 cores at the extremes; most
resizes went to 6 (217) or 7 (183), counted per resize, not by time spent
there. Sampled live each second (the rule averages over ≥5 s windows):

| Cores | Busy | `cpu.pressure` some | Rule that fires |
|---|---|---|---|
| 6 | 64–83% | 5–6% | grow: waiting > 5% |
| 7 | 53–65% | ~2% | shrink when busy × 7/6 < 70%, i.e. busy under 60% (62–76% here; most windows fell under) |

The two rules in `sized_cores` (`watcher.nix`) overlap. Grow fires on busy
> 85% or waiting > 5%; shrink checks utilisation only, so a game that waits
at 6 cores and idles at 7 is stable at neither. Every resize
also re-pins all game threads.

**Facts**
- PSI "some" counts any delayed task, normalised to min(tasks, CPUs)
  (`kernel/sched/psi.c`). When the game's workers wake together on
  fewer than 16 CPUs, some > 0 by construction, even with no contention from
  outside the cgroup. **[local]** Cyberpunk runs 16 `redDispatcher*` worker
  threads. Cgroup CPU "full" means every non-idle task in the
  cgroup is delayed.
- Kubernetes' static CPU manager hands out exclusive logical CPUs for the
  pod's lifetime and never resizes them; `full-pcpus-only` makes them whole
  physical cores, avoiding SMT neighbours.
- Heracles (Google), the main dynamic colocation design:
  - polls every 15 s and acts on the latency-critical workload's tail latency
    against its SLO, not on utilisation;
  - leaves a gap between thresholds (batch work off above 85% load, back on
    below 80%);
  - on any violation, gives everything back to the latency-critical workload
    for ~5 min;
  - moves one core at a time and converges in ~30 s.
- Meta's TMO/senpai backs off fast and probes slowly.

**Judgement**
- Average utilisation hides that a game's work arrives in bursts each frame,
  so a shrink rule based on utilisation will always fight a grow rule based
  on pressure.
- If sizing stays dynamic, it needs Heracles' shape:
  - a signal tied to frames (cgroup CPU "full", or p99 frame time);
  - a large gap between the grow and shrink thresholds;
  - an immediate jump to the whole CCD on a breach;
  - shrinking one core only after at least 60 s of sustained slack.
- The smallest fix to the current code: shrink only while waiting is also
  low, plus a dwell time.
- The research agent recommended giving the game the whole V-Cache CCD for
  the session. **ADR 0027 measured that worse** (its option 2): whole CCD
  550 FPS, p99.9 21.8 ms vs 4 owned cores 674 FPS, p99.9 2.9 ms (Rocket League,
  32-worker stress load). Both of those were fixed allocations, so the ADR
  does not test static against dynamic.
  - The runs were confounded: the 4-core run also had the L3 split and let
    background work use the spare V-Cache cores; the whole-CCD run had
    neither.
  - Re-measure whole CCD with the same L3 split before reopening option 2.

## 2. How others isolate games

**Facts**
- **gamemode:**
  - `pin_cores`/`park_cores` autodetect only the 7900X3D/7950X3D. Issue #453
    reports pinning cost FPS on a 7900X3D and parking not working.
  - Issue #437: renice is a no-op across cgroups. The fix suggested there is a
    per-game cgroup with `cpu.weight`, which is what `game.slice` does.
- **CachyOS:**
  - `game-performance` switches power profile and scx mode; no CCD placement
    found.
  - ananicy-cpp supports `x3d_mode` and per-rule `"cpuset": "x3d-cache"`
    (affinity by process name).
- **sched_ext:**
  - `scx_lavd` (Valve-funded) targets single-CCX systems and has no
    X3D/prefcore option.
  - `scx_bpfland --primary-domain` ranks CPUs by the kernel's asymmetric
    packing priorities, which amd-pstate prefcore feeds.
  - No X3D awareness found in flash or p2dq. `scx_ghostbrew` claims V-Cache
    steering. **[unverified]**
- **Kernel:** `amd_3d_vcache` (6.13+) has `amd_x3d_mode` = cache|frequency. It
  only reorders amd-pstate preferred cores; it pins nothing.
  - **[local]** Mode is `cache`; prefcore ranks cpu0 231 vs cpu8 201; sched_ext
    is disabled.
- **Windows:** AMD's provisioning service plus Game Mode parks the frequency
  CCD once Game Bar sees a game. The V-Cache Optimizer only reorders preferred
  cores.
- **SteamOS/gamescope:** no CCD isolation found (the Deck has one CCX).
  **[unverified]**

**Judgement:** Windows reaches the same end state, the game alone on the
cache CCD, by parking the other CCD, which the design rejects because it takes
the background's cores away. Preferred-core ranking and scx placement only
bias where idle threads land; neither stops a heavy load (40 on 2026-12-25,
60–100 in the ADR) spilling onto the cache CCD. Keep the fence and
`cache` mode.

## 3. IO and memory

**Facts**
- **[local]** nvme0n1 uses the `none` scheduler and `io.cost.qos` is empty.
  Nothing sets `IOWeight` today, but any `IOWeight`/`io.weight` added would be
  inert: only BFQ or iocost enforce it.
- The IOCost paper (ASPLOS '22) found io.latency gave poor proportional
  control. resctl-demo configures iocost only.
- BFQ costs CPU per request but can cut foreground p99 under interference.
- **[local]** System IO "full" was ~17%, but `game.slice` io.pressure is
  0.00 during play. Hyprland's service reads ~89% because it waits in
  `nv_drm_atomic_commit`, which counts as IO wait; that is GPU commit, not disk.
- Meta recommends memory protection (`memory.low`) over limits.
  - **[local]** `game.slice` `memory.low` = 0, but cgroup2 is mounted with
    `memory_recursiveprot`, so it shares `user.slice`'s 64 GiB `MemoryLow`
    (`hosts/nixos/demon/memory.nix`). Cyberpunk VmRSS 5.5 GiB, VmSwap 0.
    Memory PSI ≈ 0.

**Judgement:** IO isolation is not needed for this case. Revisit only if
`game.slice/io.pressure` shows stalls, and then use iocost, not io.latency.
Memory needs nothing more: the inherited protection already keeps the game
out of zram.

## 4. L3 split (resctrl CAT)

**Facts**
- **[local]** `cat_l3`, 16-bit mask. Domain 0 is the 96 MB V-Cache L3, so one
  way is about 6 MB.
  - Masks while playing: game `fff0`, default group `f`, which do not overlap.
  - Hyprland, Steam and kernel threads stay in the default group, so they get
    24 MB of the V-Cache L3.
- Heracles found an exclusive split can be worse than none. Its safer form
  lets the latency-critical workload see the whole cache and confines only
  batch work.
- No measured CAT benefit on consumer X3D found. **[unverified]**

**Judgement:** with background work already fenced off the cache CCD by
cpuset, the split mostly limits the compositor and Steam. Test game `ffff`
(overlapping the default `f`) against the current split by p99 frame time.

## 5. Audio under load

**Facts**
- pipewire-pulse sends `OVERFLOW` when a client writes past the stream's
  `maxlength`. **[local]** Cyberpunk's stream (F32LE, 2 ch, 48 kHz) has
  maxlength 11776 bytes (~31 ms) and tlength 9600 (25 ms), against a
  1024/96000 (10.7 ms) graph. PipeWire runs in
  `session.slice`, unfenced, data loop at RR 20.
- Wine maps thread priorities to nice only when RLIMIT_NICE > 20; otherwise
  Proton warns and ignores them. Upstream Wine gives audio threads no RT.
- Usual fixes:
  - `PULSE_LATENCY_MSEC` (60–400 reported; its effect is disputed, PipeWire
    #1769);
  - a pipewire-pulse rule raising `pulse.min.quantum`/`pulse.min.req` for
    Wine clients.

**Judgement:** the dropouts are not proven to come from the resizer. A larger
client buffer covers stalls from any cause. Raising RLIMIT_NICE lets Wine
prioritise its own audio thread.

## Next measurements

1. Cyberpunk with resizing fixed (built 2026-12-25, see the design addendum): do the
   `OVERFLOW` lines stop?
2. Static 8 cores vs dynamic, both with the same L3 split, MangoHud p99/p99.9.
3. Game L3 `ffff` vs `fff0`.

## Sources

- https://docs.kernel.org/accounting/psi.html
- https://github.com/torvalds/linux/blob/master/kernel/sched/psi.c
- https://kubernetes.io/docs/concepts/policy/node-resource-managers/
- https://kubernetes.io/blog/2024/12/16/cpumanager-strict-cpu-reservation/
- https://research.google.com/pubs/archive/43792.pdf
- http://csl.stanford.edu/~christos/publications/2016.heracles.tocs.pdf
- https://github.com/facebookincubator/senpai
- https://engineering.fb.com/2022/06/20/data-infrastructure/transparent-memory-offloading-more-memory-at-a-fraction-of-the-cost-and-power/
- https://facebookmicrosites.github.io/cgroup2/docs/overview
- https://github.com/FeralInteractive/gamemode/issues/437
- https://github.com/FeralInteractive/gamemode/issues/453
- https://github.com/FeralInteractive/gamemode/blob/master/example/gamemode.ini
- https://gitlab.com/ananicy-cpp/ananicy-cpp
- https://github.com/CachyOS/CachyOS-Settings/issues/86
- https://github.com/sched-ext/scx/tree/main/scheds/rust/scx_lavd
- https://github.com/sched-ext/scx/blob/main/scheds/rust/scx_bpfland/src/main.rs
- https://github.com/GhostKellz/ghostbrew
- https://docs.kernel.org/admin-guide/pm/amd-pstate.html
- https://www.phoronix.com/review/amd-3d-vcache-optimizer-9950x3d
- https://www.techspot.com/review/2965-amd-ryzen-9-9950x3d/
- https://bitsum.com/amd-x3d-ccd-affinity/
- https://www.cs.cmu.edu/~dskarlat/publications/iocost_asplos22.pdf
- https://facebookmicrosites.github.io/resctl-demo-website/docs/demo_docs/configurations/
- https://www.freedesktop.org/software/systemd/man/devel/systemd.resource-control.html
- https://atlarge-research.com/pdfs/2024-io-schedulers.pdf
- https://docs.kernel.org/filesystems/resctrl.html
- https://gitlab.freedesktop.org/pipewire/pipewire/-/blob/master/src/modules/module-protocol-pulse/server.c
- https://docs.pipewire.org/page_module_protocol_pulse.html
- https://github.com/ValveSoftware/Proton/issues/7031
