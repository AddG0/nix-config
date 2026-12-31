# Builders for `wayland.windowManager.hyprland.settings` in Hyprland's Lua config: binds, dispatchers, environment and start commands.
{lib}: let
  inherit (lib.generators) mkLuaInline;
in rec {
  # A Nix value as Lua text, on one line to keep generated binds and scripts readable.
  toLua = lib.generators.toLua {multiline = false;};

  # dsp "window.pin" {action = "toggle";} is hl.dsp.window.pin({action = "toggle"}); null passes no argument.
  dsp = name: arg:
    mkLuaInline "hl.dsp.${name}(${lib.optionalString (arg != null) (toLua arg)})";
  exec = dsp "exec_cmd";

  # Keys as Hyprland's Lua spells them: "SUPER + SHIFT + Q".
  bind = bindWith {};
  # opts are hl.bind's flags, e.g. {locked = true;} for a bind that works on the lock screen.
  bindWith = opts: keys: dispatcher: {_args = [keys dispatcher] ++ lib.optional (opts != {}) opts;};

  env = lib.mapAttrsToList (name: value: {_args = [name value];});

  # An `on` entry running the command once per session, when Hyprland starts.
  onStart = command: {_args = ["hyprland.start" (mkLuaInline "function() hl.exec_cmd(${toLua command}) end")];};
}
