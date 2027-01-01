# Discord-style mute/unmute cue whenever the default mic is muted, by any app or key; a pactl daemon since WirePlumber 0.5 scripts can't run programs.
{
  pkgs,
  lib,
  ...
}: let
  muteSound = pkgs.fetchurl {
    url = "https://www.myinstants.com/media/sounds/discordmute_IZNcLx2.mp3";
    sha256 = "4c73fcd425d8dddfef0d2ad970f2fd414be7eb1d190f49b7098e8d638f438039";
  };
  unmuteSound = pkgs.fetchurl {
    url = "https://www.myinstants.com/media/sounds/discord-unmute-sound.mp3";
    sha256 = "b7f6ec23ccabb8183ee2e8073fd4213cffa2241a312bdb1105ee9f0b2cca5576";
  };

  daemon = pkgs.callPackage ./daemon.nix {inherit muteSound unmuteSound;};
in {
  systemd.user.services.mic-mute-sound = {
    Unit = {
      Description = "Play a sound on default-mic mute/unmute transitions";
      After = ["pipewire.service" "wireplumber.service"];
      Wants = ["pipewire.service" "wireplumber.service"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      Type = "simple";
      ExecStart = lib.getExe daemon;
      # `pactl subscribe` exits 0 when pipewire-pulse restarts under it.
      Restart = "always";
      RestartSec = 5; # under systemd's 5-starts-in-10s limit if pipewire is down
    };
    Install.WantedBy = ["graphical-session.target"];
  };
}
