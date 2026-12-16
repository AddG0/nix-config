# Repacks ClickUp's app.asar with our edits: the transparent-window patch to main.js, so a theme with alpha shows the blur, and our scripts appended to preload.js.
_: _final: prev: let
  inherit (prev.lib) concatMapStringsSep escapeShellArg;

  # Minified names: a ClickUp update that renames them fails the build instead of dropping the change.
  mainBundleReplacements = [
    {
      anchor = ''minHeight:640,titleBarStyle:"hiddenInset",show:!0,backgroundColor:o.G.getBackgroundColor(),'';
      patch = ''minHeight:640,titleBarStyle:"hiddenInset",show:!0,transparent:!0,backgroundColor:"#00000000",'';
    }
    # Repaints every window opaque on each system theme change.
    {
      anchor = "c.BrowserWindow.getAllWindows().forEach(t=>{t.setBackgroundColor(e)})";
      patch = "void 0";
    }
  ];

  # Exposed as `clickup.withPreloadScripts` for home config's theme; it rebuilds from `prev.clickup`, so a later clickup overlay is silently dropped.
  withPreloadScripts = extraScripts:
    prev.clickup.overrideAttrs (old: let
      inherit (old) pname version;

      contents = prev.appimageTools.extract {
        inherit pname version;
        inherit (old.src) src;
        postExtract = ''
          asar=$out/resources/app.asar
          work=$(mktemp -d)
          chmod -R u+w $out/resources

          ${prev.asar}/bin/asar extract "$asar" "$work/app"
          if [ ! -f "$work/app/preload.js" ]; then
            echo "clickup-repack-app-asar: app.asar has no preload.js to append to; re-derive the patch for ${version}" >&2
            exit 1
          fi
          substitute ${./hide-update-toast.js} "$work/toast.js" --subst-var-by version ${version}
          if grep -q '@version@' "$work/toast.js"; then
            echo "clickup-repack-app-asar: @version@ left unsubstituted in toast.js" >&2
            exit 1
          fi
          cat "$work/toast.js" ${./ignore-super.js} ${toString extraScripts} >> "$work/app/preload.js"

          substituteInPlace "$work/app/main.js" \
            ${concatMapStringsSep " \\\n  " (r: "--replace-fail ${escapeShellArg r.anchor} ${escapeShellArg r.patch}") mainBundleReplacements}

          # A syntax error here only shows at runtime, as a blank or crashing window.
          ${prev.nodejs}/bin/node --check "$work/app/preload.js"
          ${prev.nodejs}/bin/node --check "$work/app/main.js"

          unpackedBefore=$(cd "$asar.unpacked" && find . -type f | sort)
          unpackDirs=$(cd "$asar.unpacked" && find . -name package.json -printf '%h\n' | sed 's#^\./##' | sort -u | paste -sd,)
          rm -rf "$asar" "$asar.unpacked"
          ${prev.asar}/bin/asar pack "$work/app" "$asar" --unpack-dir "{$unpackDirs}"

          unpackedAfter=$(cd "$asar.unpacked" && find . -type f | sort)
          if [ "$unpackedBefore" != "$unpackedAfter" ]; then
            echo "clickup-repack-app-asar: repacked app.asar.unpacked no longer matches upstream's file list:" >&2
            diff <(echo "$unpackedBefore") <(echo "$unpackedAfter") >&2
            exit 1
          fi
        '';
      };
    in {
      src = prev.appimageTools.wrapAppImage {
        inherit pname version contents;
        extraPkgs = pkgs: [pkgs.libxkbfile];
      };
      passthru =
        (old.passthru or {})
        // {
          withPreloadScripts = scripts: withPreloadScripts (extraScripts ++ scripts);
        };
    });
in
  prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
    clickup = withPreloadScripts [];
  }
