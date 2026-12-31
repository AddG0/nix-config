# lib.custom.hyprland: the Lua that binds, dispatchers, environment and start commands render to in hyprland.lua.
{lib, ...}: let
  hypr = lib.custom.hyprland;
in {
  testDispatcherWithoutAnArgumentIsCalledEmpty = {
    inherit ((hypr.dsp "exit" null)) expr;
    expected = "hl.dsp.exit()";
  };
  testDispatcherArgumentsStayOnOneLineForHyprctl = {
    inherit ((hypr.dsp "workspace.move" {
      workspace = "1";
      monitor = "DP-3";
    })) expr;
    expected = ''hl.dsp.workspace.move({ ["monitor"] = "DP-3", ["workspace"] = "1" })'';
  };
  testCommandQuotesAreEscaped = {
    inherit ((hypr.exec ''notify-send "hi"'')) expr;
    expected = ''hl.dsp.exec_cmd("notify-send \"hi\"")'';
  };
  testEnvironmentBecomesNameValuePairs = {
    expr = hypr.env {TZDIR = "/etc/zoneinfo";};
    expected = [{_args = ["TZDIR" "/etc/zoneinfo"];}];
  };
  testStartCommandRunsOnHyprlandsStartEvent = {
    expr = let
      inherit (hypr.onStart "waybar") _args;
    in [(lib.head _args) (lib.last _args).expr];
    expected = ["hyprland.start" ''function() hl.exec_cmd("waybar") end''];
  };
  testPlainBindPassesNoFlags = {
    expr = hypr.bind "SUPER + a" "x";
    expected._args = ["SUPER + a" "x"];
  };
  testBindFlagsFollowTheDispatcher = {
    expr = hypr.bindWith {locked = true;} "XF86AudioMute" "x";
    expected._args = ["XF86AudioMute" "x" {locked = true;}];
  };
}
