# The VR layout ../../../_monitor-layout.nix computes from declared monitors, which steamvr-monitor-layout and SDR game mode both apply.
{lib, ...}: let
  inherit (import ../../../_monitor-layout.nix {inherit lib;}) layout;
  monitor = output: x: extra:
    {
      inherit output x;
      enabled = true;
      width = 3840;
      height = 2160;
      y = 0;
      scale = 1;
      transform = "normal";
      refreshRate = 144;
      vrRefreshRate = null;
      vrScale = null;
    }
    // extra;
  placed = monitors: map (m: {inherit (m) output x scale refreshRate;}) (layout monitors);
in {
  testScalingAMonitorMovesTheOnesRightOfItLeftByWhatItShrank = {
    expr = placed [(monitor "DP-2" 0 {vrScale = 2;}) (monitor "DP-3" 3840 {}) (monitor "HDMI-A-1" 7680 {})];
    expected = [
      {
        output = "DP-2";
        x = 0;
        scale = 2;
        refreshRate = 144;
      }
      {
        output = "DP-3";
        x = 1920;
        scale = 1;
        refreshRate = 144;
      }
      {
        output = "HDMI-A-1";
        x = 5760;
        scale = 1;
        refreshRate = 144;
      }
    ];
  };
  testARotatedMonitorShrinksByItsHeight = {
    expr = map (m: m.x) (layout [
      (monitor "HDMI-A-1" 0 {
        transform = "270";
        scale = 1.2;
        vrScale = 2.4;
      })
      (monitor "DP-3" 1800 {})
    ]);
    expected = [0 900];
  };
  testMonitorsLeftOfAScaledOneStayPut = {
    expr = map (m: m.x) (layout [(monitor "DP-2" 0 {}) (monitor "DP-3" 3840 {vrScale = 2;})]);
    expected = [0 3840];
  };
  testADisabledMonitorMovesNothing = {
    expr = map (m: m.x) (layout [
      (monitor "DP-2" 0 {
        enabled = false;
        vrScale = 2;
      })
      (monitor "DP-3" 3840 {})
    ]);
    expected = [0 3840];
  };
  testTheVrRateReplacesTheDeclaredOne = {
    expr = map (m: m.refreshRate) (layout [
      (monitor "DP-3" 0 {
        refreshRate = 240;
        vrRefreshRate = 144;
      })
    ]);
    expected = [144];
  };
  testAMonitorStackedUnderAScaledOneDoesNotShiftTheRowBeside = {
    expr = map (m: m.x) (layout [
      (monitor "A" 0 {vrScale = 2;})
      (monitor "B" 0 {
        y = 2160;
        vrScale = 2;
      })
      (monitor "C" 3840 {})
    ]);
    expected = [0 0 1920];
  };
  testAMonitorInAnotherRowStaysPut = {
    expr = map (m: m.x) (layout [
      (monitor "A" 0 {vrScale = 2;})
      (monitor "L" 1000 {
        y = 2160;
        width = 1920;
        height = 1080;
      })
    ]);
    expected = [0 1000];
  };
  testIntegerScalesRoundTheLogicalWidth = {
    expr = map (m: m.x) (layout [
      (monitor "A" 0 {
        width = 2000;
        vrScale = 3;
      })
      (monitor "B" 2000 {})
    ]);
    # 2000 / 3 rounds to 667, so B moves 1333 left.
    expected = [0 667];
  };
}
