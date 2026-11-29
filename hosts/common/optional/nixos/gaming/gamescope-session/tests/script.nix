# gamescope-set-display against a fake sysfs and a fake modetest whose output outruns a pipe buffer; ./set-display.bats.
{
  harness,
  pkgs,
  lib,
  ...
}: let
  # The Samsung's HDMI connector, vrr_capable first, then enough modes that an awk
  # quitting early leaves modetest writing into a closed pipe.
  modetest = pkgs.writeShellScriptBin "modetest" ''
    printf 'id\tencoder\tstatus\t\tname\t\tsize (mm)\tmodes\tencoders\n'
    printf '200\t201\tconnected\tHDMI-A-1\t1210x680\t40\t201\n'
    printf '  props:\n\t45 vrr_capable:\n\t\tflags: immutable range\n\t\tvalues: 0 1\n\t\tvalue: 1\n'
    for _ in $(seq 20000); do
      printf '  #0 3840x2160 30.00 3840 4016 4104 4400 2160 2168 2178 2250 297000 flags: phsync, pvsync; type: driver\n'
    done
  '';

  display = import ../display.nix {
    pkgs = pkgs // {libdrm = modetest;};
    steamBin = "${pkgs.coreutils}/bin/false";
    marker = ''"$BATS_TEST_TMPDIR/next"'';
    sessionFlag = ''"$BATS_TEST_TMPDIR/session"'';
    drmRoot = ''"$DRM_ROOT"'';
  };
in
  harness.bats "gamescope-set-display" [./set-display.bats] {
    setDisplay = lib.getExe display.setDisplay;
  }
