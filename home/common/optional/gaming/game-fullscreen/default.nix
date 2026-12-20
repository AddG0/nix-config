# Fullscreens each game window as it opens, on the primary monitor, under Hyprland, niri and Plasma; a splash screen that closes within a few seconds is left alone. Recorded behaviour and design: docs/work/game-windows/research.md.
{
  config,
  lib,
  osConfig ? null,
  pkgs,
  ...
}: let
  # Desktops move games to their primary monitor; a laptop's primary flag can only name its panel, so games stay where they open.
  output =
    if config.hostSpec.hostType == "laptop"
    then ""
    else (lib.findFirst (m: m.primary) {output = "";} config.display.monitors).output;
  games = lib.concatMapStringsSep "|" (class: "(${class})") config.gaming.windowClasses;

  # The shared policy on one compositor's backend, fed that compositor's event stream.
  watcher = {
    name,
    backend,
    compositor,
    events,
  }: let
    policy = pkgs.writeShellApplication {
      name = "game-fullscreen-${name}";
      runtimeInputs = [compositor pkgs.coreutils pkgs.gnugrep pkgs.jq];
      text = builtins.readFile backend + builtins.readFile ./policy.sh;
    };
  in
    pkgs.writeShellApplication {
      name = "game-fullscreen-${name}-watch";
      runtimeInputs = [compositor pkgs.socat];
      text = ''
        export GAME_CLASSES=${lib.escapeShellArg games}
        ${events} | ${lib.getExe policy} ${lib.escapeShellArg output}
      '';
    };

  service = sessionUnit: watch: {
    Unit = {
      Description = "Fullscreen each game window as it opens, on the primary monitor, leaving splash screens be";
      After = ["graphical-session.target"];
      PartOf = [sessionUnit];
    };
    Service = {
      ExecStart = lib.getExe watch;
      Restart = "always";
      RestartSec = 5;
    };
    Install.WantedBy = [sessionUnit];
  };
in {
  # A splash it leaves floating opens mid-monitor, not at a stale spot off-screen in the VR layout.
  wayland.windowManager.hyprland.settings.windowrule = [
    "center 1, match:tag game, match:float 1"
    # Games in their own windowed mode unfullscreen themselves seconds after the policy fullscreens them (Overwatch did).
    # Not gamescope: with its -f request ignored it unmaps its window right after mapping it (Mini Motorways).
    "suppress_event fullscreen, match:tag game, match:class negative:^(gamescope)$"
  ];

  systemd.user.services = {
    game-fullscreen-hyprland = lib.mkIf config.wayland.windowManager.hyprland.enable (service config.lib.hyprland.sessionUnit (watcher {
      name = "hyprland";
      backend = ./hyprland.sh;
      compositor = config.wayland.windowManager.hyprland.package;
      events = ''socat -U - UNIX-CONNECT:"$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"'';
    }));
    # niri's options exist on every NixOS host, so ask the system whether it runs niri.
    game-fullscreen-niri = lib.mkIf (osConfig.programs.niri.enable or false) (service "niri.service" (watcher {
      name = "niri";
      backend = ./niri.sh;
      compositor = config.programs.niri.package;
      events = "niri msg --json event-stream";
    }));
  };

  # Plasma runs the same policy inside KWin, as a script KWin loads at login.
  xdg.dataFile."kwin/scripts/gamefullscreen" = lib.mkIf config.programs.plasma.enable {source = ./kwin;};
  programs.plasma.configFile.kwinrc = lib.mkIf config.programs.plasma.enable {
    Plugins.gamefullscreenEnabled = true;
    Script-gamefullscreen = {
      Games = games;
      Output = output;
    };
  };
}
