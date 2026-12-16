# Makes Slack's main window transparent on Linux, as Slack already does for Windows 11 acrylic, so a theme with alpha shows the blur behind it.
#
# Drop once Slack offers a transparent window on Linux.
_: _final: prev: let
  inherit (prev.lib) concatMapStringsSep escapeShellArg;

  # Minified names: a Slack update that renames them fails the build instead of dropping the change.
  mainBundleReplacements = [
    {
      anchor = "frame:!(_||f),transparent:fe,";
      patch = "frame:!(_||f),transparent:!0,";
    }
    {
      anchor = "acceptFirstMouse:!f,backgroundColor:ee,";
      patch = "acceptFirstMouse:!f,backgroundColor:\"#00000000\",";
    }
    # Repaints the main window opaque once the web app has loaded.
    {
      anchor = "_.setBackgroundColor(Np(y,f.environment.clientEnvironment,!1))";
      patch = "void 0";
    }
  ];
in
  prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
    slack = prev.slack.overrideAttrs (old: {
      nativeBuildInputs = old.nativeBuildInputs ++ [prev.asar prev.nodejs];
      postInstall =
        (old.postInstall or "")
        + ''
          asar extract $out/lib/slack/resources/app.asar slack-window
          substituteInPlace slack-window/dist/main.bundle.cjs \
            ${concatMapStringsSep " \\\n  " (r: "--replace-fail ${escapeShellArg r.anchor} ${escapeShellArg r.patch}") mainBundleReplacements}
          node --check slack-window/dist/main.bundle.cjs
          asar pack slack-window $out/lib/slack/resources/app.asar --unpack "*.node"
        '';
    });
  }
