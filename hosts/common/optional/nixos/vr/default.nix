# SteamVR on NixOS; a headset also needs a free display head (home/common/optional/gaming/steam/steamvr-refresh-rates).
{
  config,
  lib,
  pkgs,
  ...
}: let
  launcher = "/home/${config.hostSpec.primaryUsername}/.local/share/Steam/steamapps/common/SteamVR/bin/linux64/vrcompositor-launcher";
in {
  imports = [./bigscreen-beyond.nix];

  # NVIDIA direct mode tears whenever a VRR-capable monitor is connected; cost: no monitor offers VRR.
  boot.kernelParams = lib.optional (lib.elem "nvidia" config.services.xserver.videoDrivers) "nvidia-modeset.conceal_vrr_caps=1";

  # vrcompositor exhausts the 1024 fd soft limit in seconds, then crashes in libnvidia-glcore.
  systemd.user.settings.Manager.DefaultLimitNOFILE = "524288:524288";

  # SteamVR dlopens the unversioned libdrm.so for the DRM lease.
  programs.steam.extraPackages = [pkgs.libdrm];

  # SteamVR's own pkexec setcap fails inside pressure-vessel. Not PathChanged: setcap's xattr write would retrigger it.
  systemd.paths.steamvr-setcap = {
    description = "Watch SteamVR vrcompositor-launcher for capability application";
    pathConfig = {
      PathExists = launcher;
      Unit = "steamvr-setcap.service";
    };
    wantedBy = ["multi-user.target"];
  };

  systemd.services.steamvr-setcap = {
    description = "Apply CAP_SYS_NICE to SteamVR vrcompositor-launcher";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      # The launcher still logs "Failed to raise ambient cap"; harmless, RLIMIT_RTPRIO 95 gives SCHED_RR anyway.
      ExecStart = "${pkgs.libcap}/bin/setcap cap_sys_nice+eip ${launcher}";
    };
  };
}
