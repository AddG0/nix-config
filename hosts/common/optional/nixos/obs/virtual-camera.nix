# OBS's virtual camera, announced to browsers that are already running when OBS starts feeding it.
{
  programs.obs-studio.enableVirtualCamera = true;

  # Firefox only re-reads its camera list when /dev/v4l/by-path changes, so the link comes and goes with OBS's feed.
  services.udev.extraRules = ''
    ACTION=="change", SUBSYSTEM=="video4linux", ENV{ID_V4L2LOOPBACK_CAPABILITIES}==":capture:", SYMLINK+="v4l/by-path/obs-virtual-camera"
  '';
}
