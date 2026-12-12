{
  config,
  inputs,
  pkgs,
  lib,
  ...
}: {
  imports = lib.flatten [
    # lib.custom.suites.ai.home
    # lib.custom.suites.virtualization.home
    lib.custom.suites.ide.home
    (with lib.custom.optional.home; [browsers.zen comms.discord comms.slack ghostty helper-scripts])
    (with lib.custom.optional.home.development; [
      gcloud
      # jupyter-notebook
      postman
      # virtualization.lens
    ])
    (with lib.custom.optional.home.gaming; [epic-games-launcher minecraft])
    (with lib.custom.optional.home.media; [losslesscut spicetify tidal])
    (with lib.custom.optional.home.remote-desktop; [
      # mouseshare.lan-mouse
      # rustdesk
    ])
    (with lib.custom.optional.home.secrets; [
      # sops
      # kubeconfig
    ])
    (with lib.custom.optional.home.services; [safeeyes])
  ];

  home.file."Videos/Movies".source = config.lib.file.mkOutOfStoreSymlink "/mnt/videos";

  stylix = {
    enable = false;
    image = pkgs.fetchurl {
      url = "https://unsplash.com/photos/3l3RwQdHRHg/download?ixid=M3wxMjA3fDB8MXxhbGx8fHx8fHx8fHwxNzM2NTE4NDQ2fA&force=true";
      sha256 = "LtdnBAxruHKYE/NycsA614lL6qbGBlkrlj3EPNZ/phU=";
    };
    base16Scheme = "${inputs.tt-schemes}/base16/catppuccin-mocha.yaml";
    cursor = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Original-Classic";
      size = 24; # adjust to your display
    };
    opacity = {
      applications = 1.0;
      terminal = 1.0;
      desktop = 1.0;
      popups = 0.8;
    };
    polarity = "dark";
  };
}
