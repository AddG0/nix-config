# zephy's hybrid graphics: AMD iGPU with the RTX 3080 Ti by PRIME, kept awake for external monitors.
{
  inputs,
  config,
  lib,
  ...
}: {
  # https://medium.com/@notquitethereyet_/gaming-on-nixos-%EF%B8%8F-f98506351a24
  imports = [
    inputs.hardware.nixosModules.common-gpu-nvidia
    "${inputs.hardware}/common/gpu/nvidia/ampere"
  ];

  # Hybrid mode by default: NVIDIA available when needed.
  hardware.nvidia = {
    package = config.boot.kernelPackages.nvidiaPackages.latest;
    # The open modules fixed displays not coming back after closing the lid.
    open = true;
    powerManagement.enable = true;
    # RTD3 can't suspend the dGPU while it drives displays: GL_INNOCENT_CONTEXT_RESET crashes Hyprland.
    powerManagement.finegrained = false;

    prime = {
      amdgpuBusId = "PCI:6:0:0"; # AMD Radeon 680M (integrated)
      nvidiaBusId = "PCI:1:0:0"; # NVIDIA RTX 3080 Ti (discrete)
    };

    primeBatterySaverSpecialisation = true;
  };

  # finegrained=false leaves Ampere's default 0x03 (RTD3 on); force it off, as external monitors hang off the dGPU.
  boot.extraModprobeConfig = ''
    options nvidia NVreg_DynamicPowerManagement=0x00
  '';

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # supergfxd is the GPU switching daemon for ASUS laptops.
  services.supergfxd.settings.mode = lib.mkDefault "Hybrid";

  # Hybrid: AMD iGPU as primary compositor, NVIDIA for its connected displays
  environment.sessionVariables = {
    AQ_DRM_DEVICES = "/dev/dri/card2:/dev/dri/card1";
    # Explicit sync on multi-GPU buffers fails into GL_INNOCENT_CONTEXT_RESET crashes.
    AQ_MGPU_NO_EXPLICIT = "1";
  };

  # Specialisation: Battery-saver mode with integrated GPU only
  specialisation.battery-saver.configuration = lib.mkIf config.hardware.nvidia.primeBatterySaverSpecialisation {
    system.nixos.tags = ["battery-saver" "integrated-only"];

    # Force Integrated GPU mode on boot
    services.supergfxd.settings.mode = lib.mkForce "Integrated";
    environment.sessionVariables.AQ_DRM_DEVICES = lib.mkForce "/dev/dri/card2";
  };
}
