# Sunshine, the streaming host for Moonlight clients. Client: AV1, YUV 4:4:4, borderless, 60-80 Mbps on LAN or 20-30 on WAN, mouse optimized for remote desktop.
# Moonlight keys, with Ctrl+Alt+Shift: Z capture, L lock mouse, M mouse mode, X fullscreen, D minimize, S stats, Q quit.
{pkgs, ...}: let
  # Run the user's XDG prep scripts if present; hosts without the home-manager Hyprland integration have none, which must not fail the stream.
  prep = cmd:
    pkgs.writeShellScript "sunshine-${cmd}" ''
      SCRIPT="''${XDG_CONFIG_HOME:-$HOME/.config}/sunshine/${cmd}"
      if [ -x "$SCRIPT" ]; then
        exec "$SCRIPT"
      fi
      exit 0
    '';
in {
  # Streaming and pairing ports only: the web UI (47990) stays off the LAN, reached via localhost or Tailscale.
  networking.firewall.allowedTCPPorts = [47984 47989 48010];
  networking.firewall.allowedUDPPorts = [47998 47999 48000 48002 48010];

  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true; # KMS screen capture needs it
    openFirewall = false;
    package = pkgs.sunshine.override {cudaSupport = true;};
    settings = {
      # NVENC (RTX 5090)
      nvenc_preset = 1; # fastest, lowest latency
      nvenc_twopass = "quarter_res"; # better bitrate distribution
      nvenc_spatial_aq = "enabled"; # sharper text in flat regions
      nvenc_latency_over_power = "enabled";
      nvenc_vbv_increase = 300; # allow 3x bitrate burst on scene changes (default 100)

      # Quality — lower QP = higher quality (28 is default)
      qp = 20;

      # Keep encoding at stream FPS even when idle
      minimum_fps_target = 30;

      global_prep_cmd = builtins.toJSON [
        {
          do = "${prep "connect"}";
          undo = "${prep "disconnect"}";
        }
      ];
    };
  };
}
