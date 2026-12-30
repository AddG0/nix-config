# Autodesk Fusion 360 (CAD) under Wine, with its browser login let through Zen.
{
  config,
  lib,
  ...
}: {
  programs.fusion360.enable = true;

  # Zen blocks redirect-triggered schemes, so Fusion's adskidmgr:// login callback needs whitelisting.
  programs.zen-browser.profiles.default.settings = lib.mkIf (config.programs.zen-browser.enable or false) {
    "network.protocol-handler.external.adskidmgr" = true;
    "network.protocol-handler.expose.adskidmgr" = false;
    "network.protocol-handler.warn-external.adskidmgr" = false;
  };
}
