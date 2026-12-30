# Casting the desktop to a TV over Miracast: a patched, hardware-encoding gnome-network-displays and its Wi-Fi Direct plumbing.
{
  lib,
  pkgs,
  ...
}: let
  # No dmabuf-path patch: vapostproc leaves nothing able to rescale, so pipewiresrc runs out of formats and dies not-negotiated (-4).
  gnd = pkgs.gnome-network-displays.overrideAttrs (old: {
    patches =
      (old.patches or [])
      ++ [
        ./gnd-keepalive-quirk.patch
        ./gnd-audio-fix.patch
        ./gnd-quality.patch
        ./gnd-latency.patch
        ./gnd-gtk-thread.patch
        ./gnd-encoder-output.patch
        ./gnd-resolution-negotiation.patch
        ./gnd-pipeline-tuning.patch
        ./gnd-ui-rounding.patch
      ];
  });

  # LIBVA_DRIVER_NAME=nvidia is decode-only: with it set vah264enc never registers and GND silently falls back to software x264enc.
  gnome-network-displays-hwenc = pkgs.symlinkJoin {
    name = "gnome-network-displays-hwenc";
    paths = [gnd];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      for bin in gnome-network-displays gnome-network-displays-daemon; do
        rm "$out/bin/$bin"
        makeWrapper "${gnd}/bin/$bin" "$out/bin/$bin" \
          --unset LIBVA_DRIVER_NAME \
          --set-default GND_FALLBACK_RESOLUTION "1920x1080@60"
      done
    '';
  };
in {
  # Wi-Fi Direct discovery needs NM's P2P peer-poll patch, applied in hosts/common/core/nixos/networkmanager.
  environment.systemPackages = [
    gnome-network-displays-hwenc
  ];

  services.avahi = {
    enable = true;
    # Opened on the LAN interfaces below instead of everywhere.
    openFirewall = false;
    settings.publish = {
      disable-publishing = false;
      disable-user-service-publishing = false;
      publish-addresses = true;
      publish-workstation = true;
    };
  };

  # nixpkgs restarts wpa_supplicant on any wlan add, killing the P2P group mid-setup; RUN= resets that, and this file sorts after 99-local.rules.
  services.udev.packages = [
    (pkgs.writeTextFile {
      name = "wifi-p2p-keep-supplicant-rules";
      destination = "/etc/udev/rules.d/99-zz-wifi-p2p-keep-supplicant.rules";
      # udev rejects RUN="" as an empty value, hence a no-op rather than nothing.
      text = ''
        ACTION=="add|remove", SUBSYSTEM=="net", ENV{DEVTYPE}=="wlan", KERNEL=="p2p-*", RUN="${pkgs.coreutils}/bin/true"
      '';
    })
  ];

  # MICE sinks (Miracast over the LAN, LG webOS) reach RTSP there, not on the P2P group interface, so 7236 is open there, an unauthenticated RTSP server while casting.
  networking.firewall = {
    trustedInterfaces = ["p2p-wl+"];
    interfaces = lib.genAttrs lib.custom.lanInterfaces (_: {
      allowedTCPPorts = [7236];
      allowedUDPPorts = [5353];
    });
  };
}
