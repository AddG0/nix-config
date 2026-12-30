# Output sinks with their EQ baked in, all on the Hugo TT2 DAC, whose single stereo PCM can't tell headphones from speakers; pick the Hugo itself for no EQ.
_: let
  hugo = "alsa_output.usb-Chord_Electronics_Ltd_HugoTT2_413-001-01.analog-stereo";
in {
  audio.focalUtopia2022 = {
    enable = true;
    target = hugo;
  };

  audio.eqSinks.kw153 = {
    displayName = "KW153";
    target = hugo;

    # Cut-only, so no preamp is needed.
    preampMult = 1.0;

    # Least-squares fit to four mic positions. Left alone: 1600 Hz is interference a boost can't fill, 3150/6300 Hz the measuring SM7B's own presence rise.
    # Re-measure if speaker or room moves: 160 Hz swung 2.2-12.3 dB across positions.
    bands = [
      {
        freq = 140.0;
        q = 3.0;
        gain = -6.0;
      }
      {
        freq = 225.0;
        q = 2.0;
        gain = -8.0;
      }
    ];
  };
}
