# CachyOS kernel with BORE (a burst-aware, more responsive CPU scheduler) and ananicy/scx tuning.
# Variants: linuxPackages-cachyos-{latest,lts,bore,hardened,server}, plus -lto and march suffixes; hosts pin those (demon: -lto-zen4), not here, since freya is Intel.
{
  config,
  pkgs,
  lib,
  ...
}: {
  boot.kernelPackages = lib.mkDefault pkgs.cachyosKernels.linuxPackages-cachyos-bore;

  nix.settings = {
    substituters = ["https://cache.lantian.pub/lantian"];
    trusted-public-keys = ["lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="];
  };

  # BORE isn't topology- or LLC-aware (hybrid P/E, dual-CCD V-cache); scx_lavd, a scheduler loaded through sched_ext, keeps latency-critical game threads on the fast cores.
  services.scx-loader = {
    enable = lib.mkDefault true;
    config = {
      default_sched = lib.mkDefault "scx_lavd";
      # Autopilot, the default, packs threads onto fewer cores; --autopower follows power-profiles-daemon, and without it performance beats sitting in balanced.
      scheds.scx_lavd.auto_mode =
        if config.services.power-profiles-daemon.enable
        then ["--autopower"]
        else ["--performance"];
    };
  };

  # Auto-renice launched games above background tasks: scx picks the core, ananicy the priority and ioclass.
  services.ananicy = {
    enable = lib.mkDefault true;
    package = pkgs.ananicy-cpp;
    # FLAKE-UPDATE: drop once the nixos module's rulesProvider default stops naming the removed pkgs.ananicy (nixpkgs#541881).
    rulesProvider = pkgs.ananicy-rules-cachyos;

    # Moving SCHED_RR tasks to the root cgroup denies login1.chvt, breaking Ctrl+Alt+Fn; CachyOS ships it off too.
    settings.cgroup_realtime_workaround = lib.mkForce false;
  };

  # ananicy-cpp reads its rules only at startup, and the nixos module never restarts it when they change.
  systemd.services.ananicy-cpp.restartTriggers = lib.mkIf config.services.ananicy.enable [config.environment.etc."ananicy.d".source];
}
