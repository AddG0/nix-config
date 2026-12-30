# GameMode (Feral's tweaks while a game runs) with start/end scripts that switch power profiles to performance and restore them after.
{
  pkgs,
  config,
  lib,
  ...
}: let
  # nixpkgs pins gamemoded's PATH to just pkexec, so the scripts bring their own tools.
  runtimeInputs = with pkgs; [coreutils gnugrep gawk];

  gamemodeStartScript = lib.getExe (pkgs.writeShellApplication {
    name = "gamemode-start";
    inherit runtimeInputs;
    text = ''
      ${lib.optionalString config.services.power-profiles-daemon.enable ''
        # Save current power profile and switch to performance
        ${pkgs.power-profiles-daemon}/bin/powerprofilesctl get > /tmp/gamemode-power-profile
        ${pkgs.power-profiles-daemon}/bin/powerprofilesctl set performance
      ''}
      ${lib.optionalString (config.services.asusd.enable or false) ''
        # Save current ASUS profile
        ${pkgs.asusctl}/bin/asusctl profile -p | grep "Active profile" | awk '{print $4}' > /tmp/gamemode-asus-profile

        # Set to Performance mode
        ${pkgs.asusctl}/bin/asusctl profile -P Performance
      ''}
    '';
  });

  gamemodeEndScript = lib.getExe (pkgs.writeShellApplication {
    name = "gamemode-end";
    inherit runtimeInputs;
    text = ''
      ${lib.optionalString config.services.power-profiles-daemon.enable ''
        # Restore previous power profile
        PREVIOUS_POWER="balanced"
        if [ -f /tmp/gamemode-power-profile ]; then
          PREVIOUS_POWER=$(cat /tmp/gamemode-power-profile)
          rm /tmp/gamemode-power-profile
        fi
        ${pkgs.power-profiles-daemon}/bin/powerprofilesctl set "$PREVIOUS_POWER"
      ''}
      ${lib.optionalString (config.services.asusd.enable or false) ''
        # Restore previous ASUS profile
        PREVIOUS_PROFILE="Balanced"
        if [ -f /tmp/gamemode-asus-profile ]; then
          PREVIOUS_PROFILE=$(cat /tmp/gamemode-asus-profile)
          ${pkgs.asusctl}/bin/asusctl profile -P "$PREVIOUS_PROFILE"
          rm /tmp/gamemode-asus-profile
        fi
      ''}
    '';
  });
in {
  # Without the gamemode group its root helpers (GPU clocks, governor, SMT, sysctls) fail with `pkexec: Not authorized` on every launch.
  users.users = lib.genAttrs config.hostSpec.users (_: {extraGroups = ["gamemode"];});

  # Per-game opt-in: add `gamemoderun %command%` to the game's Steam launch options.
  programs.gamemode = {
    enable = true;
    settings = {
      # See gamemode man page for settings info
      general = {
        inhibit_screensaver = 1;
      };
      gpu = {
        apply_gpu_optimisations = "accept-responsibility";
        gpu_device = 1; # The DRM device number on the system (usually 0), ie. the number in /sys/class/drm/card0/
        # amd_performance_level only works for AMD GPUs, using custom scripts for NVIDIA instead
      };
      custom = {
        start = "${gamemodeStartScript}";
        end = "${gamemodeEndScript}";
      };
    };
  };
}
