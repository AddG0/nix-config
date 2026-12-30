# azuree's NVIDIA GPU on the proprietary driver.
{
  pkgs,
  inputs,
  config,
  ...
}: {
  # https://medium.com/@notquitethereyet_/gaming-on-nixos-%EF%B8%8F-f98506351a24
  imports = [
    inputs.hardware.nixosModules.common-gpu-nvidia
  ];

  hardware.graphics = {
    enable = true;
  };

  services.xserver.videoDrivers = ["nvidia"];

  boot.kernelParams = [
    "nvidia-drm.fbdev=1"
  ];

  hardware.nvidia = {
    modesetting.enable = true;

    # Turn on if apps crash or graphics corrupt after sleep: it saves all of VRAM, but is experimental and can break suspend.
    powerManagement.enable = false;

    # Turns the GPU off when unused; experimental, needs Turing or newer.
    powerManagement.finegrained = false;

    # NVIDIA's open kernel module (not nouveau) needs Turing or newer: https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus
    open = false;

    nvidiaSettings = true;

    prime = {
      sync.enable = false;
      offload.enable = false;
    };

    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  environment.systemPackages = with pkgs; [
    vulkan-tools
    vulkan-loader
    vulkan-validation-layers

    libva-utils
    vdpauinfo
    vulkan-tools
    vulkan-validation-layers
    libvdpau-va-gl # VDPAU on top of VA-API
    egl-wayland
    wgpu-utils
    mesa
    libglvnd
    nvitop # htop-like GPU monitor
    libGL
  ];
}
