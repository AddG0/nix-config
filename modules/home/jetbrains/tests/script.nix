# ./merge.bats over the real merge-settings.py; a theme once landed in ui.lnf.xml (UISettings, not look-and-feel) and nothing failed loudly.
{
  harness,
  pkgs,
  ...
}: let
  inherit (pkgs) coreutils diffutils gnugrep python3;

  # Stand-in Catppuccin plugin: themeProvider -> theme json -> bundledColorScheme, the chain the editor scheme resolves.
  mkFixture = pkgs.writeText "make-plugin-jar.py" ''
    import json, os, zipfile

    os.makedirs("pkg/lib", exist_ok=True)
    with zipfile.ZipFile("pkg/lib/theme.jar", "w") as z:
        z.writestr("META-INF/plugin.xml", (
            '<idea-plugin><extensions defaultExtensionNs="com.intellij">'
            '<themeProvider id="test.islands" path="/themes/islands.theme.json"/>'
            '<bundledColorScheme id="test.italics" path="/themes/italics"/>'
            '</extensions></idea-plugin>'
        ))
        z.writestr("themes/islands.theme.json", json.dumps(
            {"name": "Test Islands", "dark": True, "editorScheme": "/themes/italics.xml"}
        ))
        z.writestr("themes/italics.xml", (
            '<scheme name="Test Italics" version="142" parent_scheme="Darcula">'
            '<colors><option name="ADDED_LINES_COLOR" value="a6e3a1"/></colors>'
            '</scheme>'
        ))
        z.writestr("keymaps/base.xml", (
            '<keymap version="1" name="Test Base" parent="$default">'
            '<action id="Keep"><keyboard-shortcut first-keystroke="ctrl k"/></action>'
            '<action id="Terminal.Paste"><keyboard-shortcut first-keystroke="ctrl alt v"/></action>'
            '</keymap>'
        ))
  '';
in
  harness.bats "jetbrains-settings-merge-tests" [./merge.bats] {
    nativeBuildInputs = [coreutils diffutils gnugrep python3];
    merge = "${../merge-settings.py}";
    inherit mkFixture;
  }
