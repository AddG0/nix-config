# WayVR's wrist watch with only local time, a smaller clock, and the keyboard and edit buttons; SteamVR's dashboard recenters and fixes the floor.
# Preview it on the desktop: TESTBED=~/.config/wayvr/theme/gui/watch.xml PALETTE=Catppuccin nix shell nixpkgs#wayvr -c uidev
{
  lib,
  pkgs,
  ...
}: let
  # Writes a block at its depth in watch.xml, so it matches upstream byte for byte; --replace-fail breaks the build once upstream changes it.
  indent = spaces: block: lib.concatMapStrings (line: "${lib.fixedWidthString spaces " " ""}${line}\n") (lib.splitString "\n" (lib.removeSuffix "\n" block));

  # The clock's two extra cities, which WayVR picks from the local UTC offset.
  timezoneRow = indent 6 ''
    <div flex_direction="row" gap="8" justify_content="space_around">
      <!-- Timezone names here are only placeholders. Set your timezones via ~/.config/wayvr/conf.d -->
      <div flex_direction="column">
        <label text="Paris" _source="clock" _display="name" _timezone="0" color="secondary" size="~clock_alt_tz_size" weight="bold" align="center" />
        <label text="23:59" _source="clock" _display="time" _timezone="0" color="secondary" size="~clock_alt_size" weight="bold" align="center" />
      </div>
      <div flex_direction="column">
        <label text="New York" _source="clock" _display="name" _timezone="1" color="tertiary" size="~clock_alt_tz_size" weight="bold" align="center" />
        <label text="23:59" _source="clock" _display="time" _timezone="1" color="tertiary" size="~clock_alt_size" weight="bold" align="center" />
      </div>
    </div>
  '';

  buttonGrid = indent 10 ''
    <div flex_direction="column" gap="8">
      <div gap="8">
        <Button id="btn_keyboard" macro="button_style" _press="::OverlayToggle kbd" tooltip="EDIT_MODE.KEYBOARD" tooltip_side="left">
          <sprite src_builtin="watch/keyboard.svg" width="40" height="40" />
        </Button>
        <Button id="btn_edit_mode" macro="button_style" _press="::EditToggle" tooltip="WATCH.EDIT_MODE" tooltip_side="left">
          <sprite width="40" height="40" src="watch/edit.svg" />
        </Button>
      </div>
      <div gap="8">
        <Button macro="button_style" _press="::PlayspaceRecenter" tooltip="WATCH.RECENTER" tooltip_side="left">
          <sprite width="40" height="40" src="watch/recenter.svg" />
        </Button>
        <Button macro="button_style" _press="::PlayspaceFixFloor" tooltip="WATCH.FIX_FLOOR" tooltip_side="left">
          <sprite width="40" height="40" src="watch/fix-floor.svg" />
        </Button>
      </div>
    </div>
  '';

  # One row, so the box is only as tall as the clock and date.
  buttonRow = indent 10 ''
    <div gap="8">
      <Button id="btn_keyboard" macro="button_style" _press="::OverlayToggle kbd" tooltip="EDIT_MODE.KEYBOARD" tooltip_side="left">
        <sprite src_builtin="watch/keyboard.svg" width="40" height="40" />
      </Button>
      <Button id="btn_edit_mode" macro="button_style" _press="::EditToggle" tooltip="WATCH.EDIT_MODE" tooltip_side="left">
        <sprite width="40" height="40" src="watch/edit.svg" />
      </Button>
    </div>
  '';

  watch = pkgs.runCommand "wayvr-watch.xml" {inherit timezoneRow buttonGrid buttonRow;} ''
    substitute ${pkgs.wayvr.src}/wayvr/src/assets/gui/watch.xml $out \
      --replace-fail "$timezoneRow" "" \
      --replace-fail "$buttonGrid" "$buttonRow" \
      --replace-fail '<var key="clock0_size" value="46" />' '<var key="clock0_size" value="34" />'
  '';
in {
  xdg.configFile = {
    # WayVR loads gui/*.xml from its theme folder before its built-in copies.
    "wayvr/theme/gui/watch.xml".source = watch;
    # Sorts after the dashboard's zz-saved-config.json5, which saves every setting and would otherwise override this.
    "wayvr/conf.d/zzz-nix-watch.json".text = builtins.toJSON {clock_12h = true;};
  };
}
