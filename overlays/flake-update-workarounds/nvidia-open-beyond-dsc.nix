# NVIDIA's DSC rate control drops blocks of the Bigscreen Beyond's image; scaronni's negativo17 patches add the
# headset to the DP WAR database and give it VESA DSC 1.1 RC parameters (open-gpu-kernel-modules#1039).
# Applied to nvidiaPackages.latest in every cachyos kernel set, so a host's kernel variant doesn't matter.
# CHECK-RUNTIME: drop once the pinned driver's src/common/displayport/src/dp_wardatabase.cpp has `case 0x2709`,
# or these patches stop applying; then confirm the Beyond shows no dropped blocks without them.
_: _final: prev: let
  inherit (prev) lib;

  patchLatest = _kfinal: kprev: {
    nvidiaPackages =
      kprev.nvidiaPackages
      // {
        latest = kprev.nvidiaPackages.latest.overrideAttrs (old: {
          passthru =
            old.passthru
            // {
              open = kprev.nvidiaPackages.latest.open.overrideAttrs (o: {
                patches = (o.patches or []) ++ [./nvidia-open-beyond-dsc-dp-war.patch ./nvidia-open-beyond-dsc-rc-params.patch];
              });
            };
        });
      };
  };
in
  lib.optionalAttrs (prev ? cachyosKernels) {
    cachyosKernels =
      lib.mapAttrs (
        name: set:
          if lib.hasPrefix "linuxPackages" name && set ? extend
          then set.extend patchLatest
          else set
      )
      prev.cachyosKernels;
  }
