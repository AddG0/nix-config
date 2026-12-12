# CUPS with driverless (IPP Everywhere) printing; admin UI at localhost:631.
{lib, ...}: {
  services = {
    printing = {
      enable = true;
      # cups-browsed is the CVE-2024-47176 entry point; CUPS finds IPP printers via avahi without it.
      browsed.enable = false;
    };
    avahi = {
      enable = true;
      nssmdns4 = true;
    };
    ipp-usb.enable = true;
  };

  # remote-tv sets avahi.openFirewall = false, so mDNS opens per LAN interface instead.
  networking.firewall.interfaces = lib.genAttrs lib.custom.lanInterfaces (_: {
    allowedUDPPorts = [5353];
  });
}
