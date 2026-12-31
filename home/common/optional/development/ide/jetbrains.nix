# JetBrains IDEs with a shared plugin set and LTS JDKs linked in.
{
  pkgs,
  inputs,
  lib,
  ...
}: let
  inherit (inputs.nix-jetbrains-plugins.lib) pluginsForIde;
  resolvePlugins = ide: ids:
    builtins.attrValues (pluginsForIde pkgs ide ids);
  commonPlugins = [
    "com.github.catppuccin.jetbrains"
    "com.intellij.mermaid"
    "org.mvnsearch.plugins.justPlugin" # justfile support
    "com.intellij.plugins.vscodekeymap"
    "me.x150.intellij-code-screenshots"
    # Runs Claude Code in the IDE terminal and shows its diffs in the IDE; needs the `claude` CLI on PATH.
    "com.anthropic.code.plugin"
    # CI Aid for GitLab (third-party): completion, navigation and inspections for .gitlab-ci.yml.
    "com.github.deeepamin.gitlabciaid"
    "net.seesharpsoft.intellij.plugins.csv"
  ];
  # Big Data Tools: its meta-plugin needs zeppelin and IDEA Ultimate (see ideaBigData); these sub-plugins work anywhere.
  bigDataPlugins = [
    "com.intellij.bigdatatools.core"
    "com.intellij.bigdatatools.binary.files"
    "intellij.bigdatatools.coreUi"
    "intellij.bigdatatools.gcloud"
    "intellij.bigdatatools.azure"
    "intellij.bigdatatools.awsBase"
    "com.intellij.bigdatatools.kafka"
    "com.intellij.bigdatatools.flink"
    "com.intellij.bigdatatools.metastore.core" # Hive Metastore
    "com.intellij.bigdatatools.rfs" # remote file systems
    "com.intellij.bigdatatools.spark"
  ];
  # Zeppelin notebooks need Python community modules: bundled in PyCharm, plugins on IDEA, absent on DataGrip.
  zeppelinPlugins = ["com.intellij.bigdatatools.zeppelin"];

  # Pythonid (Python Pro) hard-depends on PythonCore since the 2025.2 split; IDEA bundles neither.
  pythonPlugins = ["PythonCore" "Pythonid"];

  # Python plugins satisfy zeppelin, which satisfies the meta-plugin's hard dep.
  ideaBigData = bigDataPlugins ++ pythonPlugins ++ zeppelinPlugins ++ ["com.intellij.bigdatatools"];

  # FLAKE-UPDATE: drop once nix-jetbrains-plugins lists 263.x builds of com.intellij.bigdatatools.
  withBigData = ide: plugins: lib.optionals (lib.versionOlder ide.version "2026.3") plugins;

  # LTS: 8, 11, 17, then every 4; newest 3 nixpkgs has, so a new LTS needs no edit.
  ltsCandidates = [8 11 17] ++ map (n: 21 + 4 * n) (lib.range 0 10);
  availableLts = builtins.filter (v: pkgs ? "jdk${toString v}") ltsCandidates;
  latestLts = lib.lists.sublist (builtins.length availableLts - 3) 3 availableLts;
  jdkLinks = lib.listToAttrs (map (v: {
      name = ".jdks/openjdk-${toString v}";
      value.source = "${pkgs."jdk${toString v}"}/lib/openjdk";
    })
    latestLts);

  mkIde = pkg: extraPlugins: {
    package = pkg;
    plugins = resolvePlugins pkg (commonPlugins ++ extraPlugins);
    settings = {
      theme = "com.github.catppuccin.mocha.islands.jetbrains";
      colorScheme = "Catppuccin Mocha";
      keymap = {
        name = "VSCode Custom";
        parent = "VSCode";
        actions = {
          EditorEscape = [];
          "Terminal.CopySelectedText" = ["ctrl shift C"];
          "Terminal.Paste" = ["ctrl shift V"];
        };
      };
      terminal.audibleBell = false;
      # Nix pins the IDE and its plugins, so in-IDE updates never stick.
      updateChecks = false;
      extra."editor.xml".EditorSettings = ''
        <option name="IS_HORIZONTAL_SCROLLING_ENABLED" value="true" />
      '';
      # backgroundColor is a signed ARGB int; -15198171 is catppuccin mocha mantle.
      extra."codeScreenshots.xml".CodeScreenshotsOptions = ''
        <option name="scale" value="2.0" />
        <option name="removeIndentation" value="true" />
        <option name="innerPadding" value="24.0" />
        <option name="outerPaddingHoriz" value="24.0" />
        <option name="outerPaddingVert" value="24.0" />
        <option name="windowRoundness" value="12" />
        <option name="showWindowControls" value="true" />
        <option name="showFileName" value="true" />
        <option name="backgroundColor" value="-15198171" />
      '';
      ignoredFilePatterns = [
        # VCS
        ".git"
        # Nix
        ".direnv"
        ".devenv"
        ".pre-commit-config.yaml"
        # Gradle
        ".gradle"
        ".kotlin"
        "bin"
        "build"
        "gradlew"
        "gradlew.bat"
        # Java LSP (jdtls) project files
        ".classpath"
        ".factorypath"
        ".project"
        ".settings"
        # Python
        "__pycache__"
      ];
    };
  };
in {
  programs.jetbrains.ides = with pkgs; {
    idea = mkIde intellij-idea (["nix-idea" "net.ashald.envfile" "org.jetbrains.plugins.go-template"] ++ withBigData intellij-idea ideaBigData);
    # Zeppelin is stranded without Spark, Metastore and the rest.
    pycharm = mkIde pycharm (withBigData pycharm (bigDataPlugins ++ zeppelinPlugins));
    # Custom JDBC driver (Pinot, ClickHouse): + → Data Source → Other → Driver tab → +, then add the JAR or Maven coords.
    datagrip = mkIde datagrip (withBigData datagrip bigDataPlugins);
    webstorm = mkIde webstorm [];
  };

  # Welcome window is fixed-size; tiling stretches it to the full column.
  wayland.windowManager.hyprland.settings.window_rule = [
    {
      match = {
        class = "^(jetbrains-idea)$";
        title = "^(Welcome to IntelliJ IDEA)$";
      };
      float = true;
    }
  ];

  programs.git.ignores = lib.custom.gitignoreFromTemplates inputs.github-gitignore-templates ["Global/JetBrains"];

  # IDEs find JDKs in ~/.jdks/; the ones they download are generic-Linux builds that won't start on NixOS.
  home.file = lib.mkIf pkgs.stdenv.hostPlatform.isLinux jdkLinks;

  home.packages = with pkgs; (
    if pkgs.stdenv.hostPlatform.isLinux
    then [
      android-studio
    ]
    else []
  );
}
