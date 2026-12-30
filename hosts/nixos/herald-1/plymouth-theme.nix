# herald-1's boot splash: a static logo centered on black.
{pkgs, ...}: let
  logo-theme =
    pkgs.runCommand "plymouth-theme-logo" {
      nativeBuildInputs = [pkgs.librsvg];
    } ''
      themeDir=$out/share/plymouth/themes/logo
      mkdir -p $themeDir

      rsvg-convert -w 400 -h 476 ${./image.svg} -o $themeDir/logo.png

      cat > $themeDir/logo.plymouth <<EOF
      [Plymouth Theme]
      Name=Logo
      Description=Static logo boot screen
      ModuleName=script

      [script]
      ImageDir=$themeDir
      ScriptFile=$themeDir/logo.script
      EOF

      cat > $themeDir/logo.script <<'EOF'
      Window.SetBackgroundTopColor(0, 0, 0);
      Window.SetBackgroundBottomColor(0, 0, 0);

      logo.image = Image("logo.png");
      logo.sprite = Sprite(logo.image);
      logo.sprite.SetX(Window.GetX() + Window.GetWidth() / 2 - logo.image.GetWidth() / 2);
      logo.sprite.SetY(Window.GetY() + Window.GetHeight() / 2 - logo.image.GetHeight() / 2);
      EOF
    '';
in {
  boot.plymouth = {
    theme = "logo";
    themePackages = [logo-theme];
  };

  # On the EFI simpledrm framebuffer plymouth goes invisible once i915 takes over, so load i915 in the initrd.
  boot.initrd.kernelModules = ["i915"];
}
