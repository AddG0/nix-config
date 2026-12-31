# Chromium for web development on Linux: native Wayland, VA-API and devtools extensions.
{
  pkgs,
  lib,
  ...
}: {
  # Flags: wiki.archlinux.org/title/Chromium, chromium docs/gpu/vaapi.md.
  programs.chromium = {
    enable = true;
    package = pkgs.chromium;
    commandLineArgs = [
      # Chromium 124+ needs this explicitly to run native Wayland.
      "--ozone-platform=wayland"

      # Zen is the default browser — silence chromium's "set as default" nag.
      "--no-default-browser-check"

      # VA-API hardware video decode, screen sharing through PipeWire, and middle-click drag scroll (off by default on Linux).
      "--enable-features=VaapiVideoDecodeLinuxGL,WebRTCPipeWireCapturer,MiddleClickAutoscroll"

      # Keeps GPU acceleration on blocklisted drivers; the chrome://flags toggle is broken (crbug 41198007).
      "--ignore-gpu-blocklist"
    ];
    extensions = [
      # Stylix's chromium target is NixOS-only, so the theme is an extension.
      {id = "bkkmolkhemgaeaeggcmfbghljjjoofoh";} # Catppuccin Mocha theme
      {id = "aeblfdkhhhdcdjpifhhbdiojplfjncoa";} # 1Password
      {id = "fmkadmapgofadopljbjfkapdkoienihi";} # React Developer Tools
      {id = "nhdogjmejiglipccpnnnanhbledajbpd";} # Vue.js devtools
      {id = "lmhkpmbekcpmknklioeibfkpmmfibljd";} # Redux DevTools
      {id = "bcjindcccaagfpapjjmafapmmgkkhgoa";} # JSON Formatter
      {id = "gppongmhjkpfnbhagpmjfkannfbllamg";} # Wappalyzer
      {id = "lhdoppojpmngadmnindnejefpokejbdd";} # axe DevTools
      {id = "pgamkpjkbfldnmemhcbekimfdnjcgkco";} # Tailwind CSS DevTools
      {id = "cdockenadnadldjbbgcallicgledbeoc";} # VisBug (click-to-edit page editor)
      {id = "jabopobgcpjmedljpbcaablpmlmfcogm";} # WhatFont
      {id = "bhlhnicpbhignbdhedgjhgdocnmhomnp";} # ColorZilla (eyedropper + gradient gen)
      {id = "dhdgffkkebhmkfjojejmpbldmpobfkfo";} # Tampermonkey (userscript manager)
      # {id = "hfjbmagddngcpeloejdejnfgbamkjaeg";} # Vimium C (Tridactyl-like page navigation)
      {id = "fkmaohpngenfoccdgceedjkfhkdcohmg";} # Figma (capture localhost → editable Figma layers)
    ];
  };

  # mkBefore so the tag lands before its consumers — Hyprland applies rules in order.
  wayland.windowManager.hyprland.settings.window_rule = lib.mkBefore [
    {
      match.class = "^(chromium-browser)$";
      tag = "+browser";
    }
  ];
}
