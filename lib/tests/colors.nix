# lib.custom.colors: an opacity becomes the hex alpha byte a translucent theme colour carries, and text on a filled accent stays readable.
{lib, ...}: let
  inherit (lib.custom.colors) withOpacity textOn;
  dark = {
    base00 = "#1e1e2e";
    base05 = "#cdd6f4";
  };
  light = {
    base00 = "#eff1f5";
    base05 = "#4c4f69";
  };
in {
  testThirtyPercentRoundsToTheNearestByte = {
    expr = withOpacity "#1e1e2e" 0.3;
    expected = "#1e1e2e4d";
  };
  testALowOpacityKeepsTwoHexDigits = {
    expr = withOpacity "#1e1e2e" 0.03;
    expected = "#1e1e2e08";
  };
  testFullOpacityIsFF = {
    expr = withOpacity "#1e1e2e" 1.0;
    expected = "#1e1e2eff";
  };
  testZeroOpacityIsFullyClear = {
    expr = withOpacity "#1e1e2e" 0;
    expected = "#1e1e2e00";
  };
  testRefusesAnOpacityAboveOne = {
    expr = withOpacity "#1e1e2e" 1.2;
    expectedError = {
      type = "ThrownError";
      msg = "colors.withOpacity: opacity 1.200000 for #1e1e2e is outside 0 to 1";
    };
  };
  testPastelFillOnADarkSchemeTakesTheBackgroundColour = {
    expr = textOn dark "#f38ba8";
    expected = dark.base00;
  };
  testDeepFillOnADarkSchemeTakesTheTextColour = {
    expr = textOn dark "#8b0000";
    expected = dark.base05;
  };
  testSaturatedFillOnALightSchemeTakesTheBackgroundColour = {
    expr = textOn light "#d20f39";
    expected = light.base00;
  };
}
