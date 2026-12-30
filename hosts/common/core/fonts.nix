# Fonts for every non-server host, with a fontconfig order that keeps CJK glyphs off Fira Code.
{
  pkgs,
  lib,
  config,
  ...
}: {
  fonts = lib.mkIf (config.hostSpec.hostType != "server") (
    {
      packages = with pkgs;
        [
          # icon fonts
          material-design-icons
          font-awesome
          # Adobe's families: Source Sans/Serif have no CJK glyphs, Source Han covers them.
          source-sans
          source-serif
          source-han-sans
          source-han-serif
          julia-mono # monospace for scientific and technical computing
          dejavu_fonts
          nerd-fonts.jetbrains-mono # VS Code's terminal font
        ]
        ++ (
          if pkgs.stdenv.hostPlatform.isDarwin
          then [
            nerd-fonts.fira-code
            nerd-fonts.iosevka
          ]
          else []
        );
    }
    // lib.optionalAttrs (!pkgs.stdenv.hostPlatform.isDarwin) {
      # Source Han after each generic chain, else fontconfig ranks Fira Code first for CJK like 「 and those glyphs render as tofu.
      fontconfig.defaultFonts = {
        sansSerif = ["DejaVu Sans" "Source Han Sans"];
        serif = ["DejaVu Serif" "Source Han Serif"];
        monospace = ["DejaVu Sans Mono" "Source Han Sans HW"];
      };
    }
  );
}
