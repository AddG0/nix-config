# Tones derived from the stylix scheme, shared as config.lib.palette.
{
  config,
  lib,
  ...
}: {
  # Shared so every target resolves the same muted tone.
  lib.palette.muted = lib.custom.colors.muted config.lib.stylix.colors.withHashtag;
}
