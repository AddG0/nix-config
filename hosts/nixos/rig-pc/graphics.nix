# rig-pc's RTX 4080, patched so gamescope can scan out HDR at 5120x1440.
{
  inputs,
  config,
  ...
}: let
  nvidia = config.boot.kernelPackages.nvidiaPackages.latest;
in {
  imports = [
    "${inputs.hardware}/common/gpu/nvidia/ada-lovelace"
  ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # 32-bit Proton titles need the i686 GL/Vulkan stack
  };

  hardware.nvidia = {
    # FLAKE-UPDATE: drop the patch once NVIDIA/open-gpu-kernel-modules#1305 ships; until then PMA VRAM ignores RMDisableNoncontigAlloc.
    package =
      nvidia
      // {
        open = nvidia.open.overrideAttrs (old: {
          patches = (old.patches or []) ++ [./nvidia-pma-noncontig.patch];
        });
      };
  };

  boot = {
    # The 7900X's unwired iGPU is a second DRM card gamescope can pick over the 4080.
    kernelParams = ["module_blacklist=amdgpu,amdxcp,snd_hda_codec_atihdmi"];
    # NVIDIA can't scan out scattered VRAM, garbling gamescope at 5120x1440 HDR (gamescope#1593); as Bazzite does.
    extraModprobeConfig = "options nvidia NVreg_RegistryDwords=RMDisableNoncontigAlloc=1";
  };
}
