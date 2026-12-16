# Debugging VS Code Extension Issues:
#   - "Help: Start Extension Bisect" - Binary search to find problematic extension
#   - "Developer: Inspect Editor Tokens and Scopes" - See what's styling an element
#   - "Extensions: Disable All Installed Extensions" - Quick isolation test
#
# Keyring fix (Hyprland/non-standard DEs):
#   Chromium doesn't detect gnome-keyring on Hyprland (upstream bug: github.com/microsoft/vscode/issues/187338).
#   Applied below via --password-store=gnome-libsecret wrapper flag.
{
  lib,
  pkgs,
  customPkgs,
  inputs,
  config,
  ...
}: let
  # Import shared extension library
  vscodeLib = import ./lib.nix {inherit lib pkgs customPkgs config;};

  # Home Manager's path for the default profile's settings.json.
  userSettingsFile =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "${config.home.homeDirectory}/Library/Application Support/Code/User/settings.json"
    else "${config.xdg.configHome}/Code/User/settings.json";

  # Wrap VS Code with env vars
  hasKubeconfig = config.home.sessionVariables ? KUBECONFIG;
  wrappedVscode =
    (pkgs.symlinkJoin {
      name = "vscode-wrapped";
      paths = [pkgs.vscode];
      buildInputs = [pkgs.makeWrapper];
      postBuild = ''
        wrapProgram $out/bin/code \
          ${lib.optionalString hasKubeconfig ''--set KUBECONFIG "${config.home.sessionVariables.KUBECONFIG}"''} \
          ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux "--add-flags --password-store=gnome-libsecret"}
      '';
    })
    // {
      inherit (pkgs.vscode) pname version;
      meta = pkgs.vscode.meta // {mainProgram = "code";};
    };
in
  vscodeLib.extraAttrs
  // {
    programs.vscode = {
      enable = true;
      package = wrappedVscode;
      # Must be true - some extensions (vscode-java-debug) write to their own directory
      mutableExtensionsDir = true;
      profiles.default = vscodeLib.defaultProfile;
    };

    assertions = [
      {
        assertion = !config.programs.vscode.profiles.default.mutableUserSettings;
        message = "vscode: settings.json is replaced by a read-only ordered copy, so the default profile can't use mutableUserSettings.";
      }
    ];

    # Attrset settings let stylix's theme and fonts merge in; the file is then rewritten with VS Code's key order.
    home.file.${userSettingsFile}.source = lib.mkForce (vscodeLib.mkSettingsJson "vscode-user-settings" config.programs.vscode.profiles.default.userSettings);

    programs.git.ignores = lib.custom.gitignoreFromTemplates inputs.github-gitignore-templates ["Global/VisualStudioCode"];
  }
