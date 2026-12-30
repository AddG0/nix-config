{
  inputs,
  config,
  ...
}: {
  imports = [
    "${inputs.hardware}/common/gpu/nvidia/turing"
  ];

  hardware.graphics.enable = true;

  hardware.nvidia.package = config.boot.kernelPackages.nvidiaPackages.stable;

  # nixos-hardware's turing (GTX 16/RTX 20) module picks the open modules, which log a burst of NVRM bad-register reads here every boot.
  hardware.nvidia.open = false;
}
