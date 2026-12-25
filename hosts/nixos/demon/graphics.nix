{
  inputs,
  config,
  ...
}: {
  imports = [
    "${inputs.hardware}/common/gpu/nvidia/blackwell"
  ];

  # Enable OpenGL
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # amdgpu drives the motherboard port the XENEON EDGE uses; the iGPU's HDMI audio is unused.
  boot.kernelParams = ["module_blacklist=snd_hda_codec_atihdmi"];

  hardware.nvidia = {
    # New Feature Branch: 610 is the first to expose nvenc API 13.1, which
    # gpu-screen-recorder demands when built against ffmpeg 9 (avcodec 63).
    package = config.boot.kernelPackages.nvidiaPackages.latest;
  };
}
