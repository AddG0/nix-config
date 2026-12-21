# Turns a monitor's night light off while a game shows on it, so the tint doesn't wash out the game. Why: ADR 0032.
{
  config,
  lib,
  pkgs,
  ...
}: let
  pause = lib.getExe (pkgs.callPackage ./pause.nix {});
in
  lib.mkIf config.wayland.windowManager.hyprland.enable {
    systemd.user = {
      targets."game-on-output@".Unit.Wants = ["night-light-pause@%i.service"];
      services."night-light-pause@" = {
        Unit = {
          Description = "Night light off on monitor %i while a game shows there";
          PartOf = ["game-on-output@%i.target"];
          # A wlsunset still starting would read as off and keep tinting the game.
          After = ["game-on-output@%i.target" "wlsunset@%i.service"];
        };
        Service = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${pause} pause %i";
          ExecStop = "${pause} resume %i";
        };
      };
    };
  }
