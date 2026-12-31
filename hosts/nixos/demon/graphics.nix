{
  inputs,
  config,
  ...
}: {
  imports = [
    "${inputs.hardware}/common/gpu/nvidia/blackwell"
  ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # amdgpu drives the motherboard port the XENEON EDGE (Corsair's touchscreen strip) uses; the iGPU's HDMI audio is unused.
  boot.kernelParams = ["module_blacklist=snd_hda_codec_atihdmi"];

  # Connector names (DP-3, HDMI-A-1) are numbered in driver load order, and display.monitors names NVIDIA's as loaded first.
  boot.extraModprobeConfig = "softdep amdgpu pre: nvidia-drm";

  hardware.nvidia = {
    # New Feature Branch: 610 first exposes nvenc API 13.1, which gpu-screen-recorder needs with ffmpeg 9 (avcodec 63).
    package = config.boot.kernelPackages.nvidiaPackages.latest;
  };
}
