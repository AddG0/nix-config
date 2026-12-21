# WayVR's wrist watch with only local time, a smaller clock, CPU use beside the batteries, and the keyboard and edit buttons; SteamVR's dashboard recenters and fixes the floor.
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
          <sprite src_builtin="@/watch/keyboard.svg" width="40" height="40" />
        </Button>
        <Button id="btn_edit_mode" macro="button_style" _press="::EditToggle" tooltip="WATCH.EDIT_MODE" tooltip_side="left">
          <sprite width="40" height="40" src="@/watch/edit.svg" />
        </Button>
      </div>
      <div gap="8">
        <Button macro="button_style" _press="::PlayspaceRecenter" tooltip="WATCH.RECENTER" tooltip_side="left">
          <sprite width="40" height="40" src="@/watch/recenter.svg" />
        </Button>
        <Button macro="button_style" _press="::PlayspaceFixFloor" tooltip="WATCH.FIX_FLOOR" tooltip_side="left">
          <sprite width="40" height="40" src="@/watch/fix-floor.svg" />
        </Button>
      </div>
    </div>
  '';

  # One row, so the box is only as tall as the clock and date.
  buttonRow = indent 10 ''
    <div gap="8">
      <Button id="btn_keyboard" macro="button_style" _press="::OverlayToggle kbd" tooltip="EDIT_MODE.KEYBOARD" tooltip_side="left">
        <sprite src_builtin="@/watch/keyboard.svg" width="40" height="40" />
      </Button>
      <Button id="btn_edit_mode" macro="button_style" _press="::EditToggle" tooltip="WATCH.EDIT_MODE" tooltip_side="left">
        <sprite width="40" height="40" src="@/watch/edit.svg" />
      </Button>
    </div>
  '';

  deviceList = indent 6 ''
    <div id="devices_root" interactable="0" gap="6" width="100%" max_width="400" flex_direction="row" flex_wrap="wrap">
      <!-- Will populate tags at runtime -->
      <!-- These are examples for uidev -->
      <Hmd idx="0" />
      <LeftHand idx="1" />
      <RightHand idx="2" />
      <Tracker idx="3" />
    </div>
  '';

  # WayVR refills devices_root when devices change, so the CPU pill, shaped like its battery pills, sits beside it; the cpu source is overlays/common/gaming/vr/wayvr/add-cpu-label.nix.
  deviceListWithCpu = indent 6 ''
    <div interactable="0" gap="6" max_width="400" flex_direction="row" align_items="center">
      <div id="devices_root" interactable="0" gap="6" flex_direction="row" flex_wrap="wrap">
        <!-- Will populate tags at runtime -->
        <!-- These are examples for uidev -->
        <Hmd idx="0" />
        <LeftHand idx="1" />
        <RightHand idx="2" />
      </div>
      <rectangle macro="decorative_rect" padding_top="4" padding_bottom="4" align_items="center" gap="8">
        <sprite width="32" height="32" src="@/watch/cpu.svg" color="on_background" />
        <label text="--%" _source="cpu" size="24" weight="bold" color="primary" />
      </rectangle>
    </div>
  '';

  watch = pkgs.runCommand "wayvr-watch.xml" {inherit timezoneRow buttonGrid buttonRow deviceList deviceListWithCpu;} ''
    substitute ${pkgs.wayvr.src}/wayvr/src/assets/gui/watch.xml $out \
      --replace-fail "$timezoneRow" "" \
      --replace-fail "$buttonGrid" "$buttonRow" \
      --replace-fail "$deviceList" "$deviceListWithCpu" \
      --replace-fail '<var key="clock0_size" value="46" />' '<var key="clock0_size" value="34" />'
  '';
in {
  xdg.configFile = {
    # WayVR loads gui/*.xml from its theme folder before its built-in copies.
    "wayvr/theme/gui/watch.xml".source = watch;
    "wayvr/theme/watch/cpu.svg".source = ./cpu.svg;
    # Sorts after the dashboard's zz-saved-config.json5, which saves every setting and would otherwise override this.
    "wayvr/conf.d/zzz-nix-watch.json".text = builtins.toJSON {clock_12h = true;};
  };
}
