# hyprpicker ignores the capture frame transform, so its freeze shows rotated outputs unrotated.
_: _final: prev: {
  hyprpicker = prev.hyprpicker.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./hyprpicker-upright-rotated-outputs.patch];
  });
}
