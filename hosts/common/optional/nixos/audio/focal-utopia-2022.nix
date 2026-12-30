# Focal Utopia 2022 headphone correction from oratory1990's measurements via AutoEq (https://autoeq.app); hosts only name the device it feeds.
{
  config,
  lib,
  ...
}: let
  cfg = config.audio.focalUtopia2022;
in {
  options.audio.focalUtopia2022 = {
    enable = lib.mkEnableOption "a Focal Utopia 2022 output sink applying the oratory1990 correction";

    target = lib.mkOption {
      type = lib.types.str;
      example = "alsa_output.usb-Chord_Electronics_Ltd_HugoTT2_413-001-01.analog-stereo";
      description = ''
        `node.name` of the sink the headphones are physically plugged into on
        this host. Find it with `wpctl status` or `pw-dump`.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    audio.eqSinks."focal-utopia-2022" = {
      displayName = "Focal Utopia";
      inherit (cfg) target;

      # 10^(-6.30/20), the cascade's 20 Hz-20 kHz peak; Nix has no pow(), so recompute by hand on a retune.
      preampMult = 0.484172;

      # Filters above ~5 kHz transfer worst: they track the measuring rig and ear shape, not the headphone alone.
      # A subset of the 10 published bands, the two cuts plus the Harman shelf pair; any other band means recomputing the preamp.
      bands = [
        # Harman bass shelf and its partner cut, a preference not a correction: drop both (and preampMult = 1.0) for the Utopia's own balance.
        {
          shape = "lowshelf";
          freq = 105.0;
          q = 0.70;
          gain = 9.1;
        }
        {
          freq = 65.0;
          q = 0.33;
          gain = -5.4;
        }
        # Corrective cuts.
        {
          freq = 1227.0;
          q = 1.92;
          gain = -3.1;
        }
        {
          freq = 5972.0;
          q = 6.00;
          gain = -3.2;
        }
      ];
    };
  };
}
