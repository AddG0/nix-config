# game-defaults' wrapper chain, the default compat tool, focused-output's compositor queries, game-output's HDR lookup,
# ReShade preset rewriting and require-controller's pad detection, each against stubs; the cases live in the .bats files beside this.
{
  harness,
  pkgs,
  lib,
  ...
}: let
  stub = name:
    pkgs.writeShellScript name ''
      echo ${name} >>"$CHAIN"
      exec "$@"
    '';

  game = pkgs.writeShellScript "game" ''
    printf '%s\n' "$@" >"$ARGV"
    echo "''${OFFLOAD:-unset}" >"$OFFLOAD_SEEN"
  '';

  gameDefaults = import ../game-defaults.nix {
    inherit lib pkgs;
    gameOutput = stub "game-output";
    gamemoderun = stub "gamemoderun";
    gamescope = [(stub "gamescope")];
    gpuOffload = ["env" "OFFLOAD=1"];
  };

  panel = {
    output = "desc:Test Panel 0x0000";
    hdr = true;
    width = 2560;
    height = 1600;
    refreshRate = 165;
  };
  # KWin reports DP-2 focused; its current mode is the second of its two.
  kscreenJson = pkgs.writeText "kscreen.json" (builtins.toJSON {
    outputs = [
      {
        name = "eDP-1";
        currentModeId = "1";
        modes = [
          {
            id = "1";
            size = {
              width = 1920;
              height = 1200;
            };
            refreshRate = 120.0;
          }
        ];
      }
      {
        name = "DP-2";
        currentModeId = "3";
        modes = [
          {
            id = "2";
            size = {
              width = 1920;
              height = 1080;
            };
            refreshRate = 60.0;
          }
          {
            id = "3";
            size = {
              width = 3440;
              height = 1440;
            };
            refreshRate = 143.981;
          }
        ];
      }
    ];
  });
  focusedOutput = import ../focused-output.nix {
    inherit lib pkgs;
    hyprctl = pkgs.writeShellScript "hyprctl" "exit 1";
    busctl = pkgs.writeShellScript "busctl" ''echo '{"type":"s","data":["DP-2"]}' '';
    kscreenDoctor = pkgs.writeShellScript "kscreen-doctor" "cat ${kscreenJson}";
  };
  gameOutput = import ../game-output.nix {
    inherit lib pkgs;
    # Prints $FOCUSED as the focused output, or fails when it is unset.
    focusedOutput = pkgs.writeShellScript "focused-output" ''[ -n "''${FOCUSED:-}" ] && echo "$FOCUSED"'';
    monitors = [panel];
    primaryMonitor = panel;
  };
  reportChain = pkgs.writeShellScript "report-chain" ''
    echo "STEAM_GAME_CHAIN=''${STEAM_GAME_CHAIN:-}"
  '';

  # A GE-Proton tree as the tool links it: manifest, compat entry, a proton and its files.
  geTool = pkgs.runCommand "fake-ge-proton" {} ''
    mkdir -p "$out/files/bin"
    printf '"manifest"\n{\n  "commandline" "/proton %%verb%%"\n  "require_tool_appid" "4183110"\n}\n' >"$out/toolmanifest.vdf"
    printf '"compatibilitytools" { "compat_tools" { "GE-Proton" {} } }\n' >"$out/compatibilitytool.vdf"
    printf '#!/bin/sh\nexit 1\n' >"$out/proton"
    touch "$out/files/bin/wine"
  '';
  compatTool = import ../compat-tool.nix {
    inherit pkgs geTool;
    gameDefaults = stub "game-defaults";
    geProton = ''"$FAKE_PROTON"'';
  };
  # A /proc/bus/input/devices with keyd's pointer, the given physical pad, and Steam Input's pad.
  inputDevices = padSysfs:
    pkgs.writeText "input-devices" ''
      N: Name="keyd virtual pointer"
      S: Sysfs=/devices/virtual/input/input22
      H: Handlers=mouse3 event22 js0

      N: Name="Xbox Wireless Controller"
      S: Sysfs=''${padSysfs}
      H: Handlers=kbd event24 js1

      N: Name="Microsoft X-Box 360 pad 0"
      S: Sysfs=/devices/virtual/input/input34
      H: Handlers=event25 js2
    '';
  requireControllerWith = padSysfs:
    import ../require-controller.nix {
      inherit lib pkgs;
      devices = inputDevices padSysfs;
    } "Test Game";

  reportHdr = pkgs.writeShellScript "report-hdr" ''
    echo "GAME_OUTPUT_HDR=$GAME_OUTPUT_HDR"
  '';
  reportMode = pkgs.writeShellScript "report-mode" ''
    echo "$GAME_OUTPUT_W $GAME_OUTPUT_H $GAME_OUTPUT_R"
  '';

  # Presets ship with Windows line endings, as AMS2 Realistic's does.
  crlf = lines: pkgs.writeText "preset.ini" (lib.concatMapStrings (line: "${line}\r\n") lines);
  presetIn = crlf [
    "Techniques=DPX@DPX.fx,HDR@FakeHDR.fx"
    "TechniqueSorting=DPX@DPX.fx,HDR@FakeHDR.fx"
    ""
    "[DPX.fx]"
    "Colorfulness=2.325000"
    "RGB_C=0.370000,0.365000,0.350000"
  ];
  presetWant = crlf [
    "Techniques=DPX@dpx.fx,HDR@fakehdr.fx"
    "TechniqueSorting=DPX@dpx.fx,HDR@fakehdr.fx"
    ""
    "[dpx.fx]"
    "Colorfulness=2.325000"
    "RGB_C=0.370000,0.365000,0.350000"
  ];
  presetOut =
    (import ../reshade.nix {
        inherit lib;
        inherit (pkgs) runCommand;
        reshadePkgs = {
          reshade = "/fake/reshade";
          d3dcompiler_47-dll = "/fake/d3dcompiler";
          reshade-shaders.override = _: "/fake/shaders";
          reshadeShaders.SweetFX = "/fake/sweetfx";
        };
      } {
        preset = presetIn;
        presetName = "Look.ini";
        packs = ["SweetFX"];
      })
    .files
    .game
    .place
    ."Look.ini"
    .source;
in
  harness.bats "steam-game-defaults" [./game-defaults.bats ./focused-output.bats ./game-output.bats ./reshade.bats ./compat-tool.bats ./require-controller.bats] {
    gameDefaults = lib.getExe gameDefaults;
    compatTool = compatTool.tool;
    inherit game focusedOutput gameOutput reportHdr reportMode reportChain presetOut presetWant;
    requireControllerBluetooth = requireControllerWith "/devices/virtual/misc/uhid/0005:045E:0B20.0006/input/input31";
    requireControllerUsb = requireControllerWith "/devices/pci0000:00/0000:00:14.0/usb3/3-2/3-2:1.0/input/input30";
  }
