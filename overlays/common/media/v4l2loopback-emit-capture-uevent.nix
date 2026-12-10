# v4l2loopback from upstream main for its capture-ready uevent (442d720, unreleased), which obs/virtual-camera.nix's udev rule needs.
_: _final: prev: let
  inherit (prev) lib;

  useMain = _kfinal: kprev: {
    v4l2loopback = kprev.v4l2loopback.overrideAttrs {
      version = "0.15.4-unstable-2026-12-03";
      src = prev.fetchFromGitHub {
        owner = "umlaeute";
        repo = "v4l2loopback";
        rev = "10231486c47a264f850f148051bc23325034bcb7";
        hash = "sha256-HceghfiptMmiiKYihTKppjPU1kKTZsdJYQ1m2mTB9HQ=";
      };
    };
  };
in
  {
    linuxPackages = prev.linuxPackages.extend useMain;
  }
  // lib.optionalAttrs (prev ? cachyosKernels) {
    cachyosKernels =
      lib.mapAttrs (
        name: set:
          if lib.hasPrefix "linuxPackages" name && set ? extend
          then set.extend useMain
          else set
      )
      prev.cachyosKernels;
  }
