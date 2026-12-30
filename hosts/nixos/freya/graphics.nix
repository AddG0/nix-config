# freya's hybrid graphics: the panel on the Intel iGPU, the NVIDIA dGPU by PRIME offload.
{
  inputs,
  config,
  lib,
  ...
}: {
  imports = [
    "${inputs.hardware}/common/gpu/nvidia/blackwell"
  ];

  # Early KMS on the iGPU the panel hangs off, or Plymouth falls back to its grey spinner; costs ~1.4 s of initrd.
  boot.initrd.kernelModules = ["xe"];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  hardware.nvidia = {
    package = config.boot.kernelPackages.nvidiaPackages.stable;

    # Saving GPU state over suspend stops the flip timeouts after long s2idle sleeps.
    powerManagement.enable = true;
    # The dGPU powers off at runtime when idle.
    powerManagement.finegrained = true;

    prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  # Offload-mode host: apps default to the iGPU, so let GPU-heavy apps opt into the dGPU.
  hostSpec.gpu.offload = "nvidia";

  # Boot "battery-saver" from the boot menu for an iGPU-only system: the dGPU's modules never load and udev removes its PCI devices.
  specialisation.battery-saver.configuration = {
    system.nixos.tags = ["battery-saver" "integrated-only"];

    # Homes come out identical here, so reuse the parent's activation units instead of evaluating them again.
    home-manager.users = lib.mkForce {};
    systemd.services = lib.mapAttrs (_: unit: {
      inherit (unit) description stopIfChanged serviceConfig wantedBy wants after before unitConfig;
      environment = removeAttrs unit.environment ["PATH"];
    }) (lib.filterAttrs (name: _: lib.hasPrefix "home-manager-" name) config.systemd.services);
    # The greeter's palette and font are read from those homes.
    services.displayManager.noctalia-greeter.settings = lib.mkForce config.services.displayManager.noctalia-greeter.settings;
    fonts.packages = lib.mkForce config.fonts.packages;

    boot.blacklistedKernelModules = [
      "nouveau"
      "nvidia"
      "nvidia_drm"
      "nvidia_modeset"
      "nvidia_uvm"
    ];

    # Removing the PCI devices is what actually powers the dGPU off.
    services.udev.extraRules = ''
      # Remove NVIDIA USB xHCI Host Controller
      ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x0c0330", ATTR{power/control}="auto", ATTR{remove}="1"
      # Remove NVIDIA USB Type-C UCSI
      ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x0c8000", ATTR{power/control}="auto", ATTR{remove}="1"
      # Remove NVIDIA Audio
      ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x040300", ATTR{power/control}="auto", ATTR{remove}="1"
      # Remove NVIDIA VGA/3D controller
      ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x03[0-9]*", ATTR{power/control}="auto", ATTR{remove}="1"
    '';

    hardware.nvidia.powerManagement.enable = lib.mkForce false;
    hardware.nvidia.powerManagement.finegrained = lib.mkForce false;

    # 60 Hz saves ~1–3 W on battery.
    services.powerStateManager = let
      panel = lib.findFirst (m: m.primary) (throw "freya battery-saver: no primary monitor in display.monitors") config.display.monitors;
    in {
      enable = true;
      hyprland = {
        outputs = [panel.output];
        onBattery.refreshRate = 60;
        onAC.refreshRate = panel.refreshRate;
      };
    };
  };
}
