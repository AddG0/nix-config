# Hex colour math over stylix schemes: mixing, contrast, opacity and readable text.
{lib}: let
  digits = "0123456789abcdef";
  digitToInt =
    lib.listToAttrs
    (lib.imap0 (i: c: lib.nameValuePair c i) (lib.stringToCharacters digits));
  intToDigit = n: builtins.substring n 1 digits;

  strip = s: lib.removePrefix "#" (lib.toLower s);
  byteAt = s: i:
    digitToInt.${builtins.substring i 1 s} * 16 + digitToInt.${builtins.substring (i + 1) 1 s};
  toByte = n: intToDigit (n / 16) + intToDigit (lib.mod n 16);

  mixColors = a: b: num: den: let
    x = strip a;
    y = strip b;
    chan = i: (byteAt x i * (den - num) + byteAt y i * num) / den;
  in
    "#" + toByte (chan 0) + toByte (chan 2) + toByte (chan 4);

  # Relative luminance; gamma 2 approximates sRGB's curve: Nix has no float pow.
  luminance = color: let
    x = strip color;
    lin = i: let v = byteAt x i / 255.0; in v * v;
  in
    0.2126 * lin 0 + 0.7152 * lin 2 + 0.0722 * lin 4;
  contrast = a: b: let
    la = luminance a;
    lb = luminance b;
  in
    if la > lb
    then (la + 0.05) / (lb + 0.05)
    else (lb + 0.05) / (la + 0.05);
in {
  # Linear mix of two hex colours, num/den of the way from a to b.
  mix = mixColors;

  # A hex colour with an alpha byte for opacity (0 to 1) appended: "#1e1e2e" 0.3 gives "#1e1e2e4d".
  withOpacity = color: opacity:
    assert lib.assertMsg (opacity >= 0 && opacity <= 1) "colors.withOpacity: opacity ${toString opacity} for ${color} is outside 0 to 1";
      color + toByte (builtins.floor (opacity * 255 + 0.5));

  # The scheme's text colour (base05) or background colour (base00), whichever reads better on a filled accent, like Material's on-* roles.
  textOn = c: fill:
    if contrast c.base05 fill >= contrast c.base00 fill
    then c.base05
    else c.base00;

  # textOn for a fill only known at runtime, as a CSS colour: relative colour syntax computes the same choice in the browser.
  textOnCss = c: fill: let
    from = strip c.base00;
    to = strip c.base05;
    threshold = (luminance c.base05 + 0.05) * (luminance c.base00 + 0.05);
    sign =
      if luminance c.base05 > luminance c.base00
      then "1"
      else "-1";
    fillOffsetLuminance = "((0.2126 * r * r + 0.7152 * g * g + 0.0722 * b * b) / 65025 + 0.05)";
    towardText = "clamp(0, ${sign} * (${toString threshold} - ${fillOffsetLuminance} * ${fillOffsetLuminance}) * 100000, 1)";
    channel = i: "calc(${toString (byteAt from i)} + ${toString (byteAt to i - byteAt from i)} * ${towardText})";
  in "rgb(from ${fill} ${channel 0} ${channel 2} ${channel 4} / 1)";

  # base16 gives base03 to comments and base04 to status bars, but schemes may pick tones unreadable on their own base00.
  muted = c: {
    text = mixColors c.base04 c.base05 2 3;
    ui = mixColors c.base04 c.base05 1 3;
  };
}
