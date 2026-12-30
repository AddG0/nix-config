# Points CSS Loader (Decky plugin that themes Steam) at steam.nix's CEF debugger port, not the default 8080; Decky's is in gaming/decky, as Jovian's later overlay supplies it.
_: _final: prev: let
  port = "21379";
in {
  addg = prev.addg.overrideScope (_: aprev: {
    decky = aprev.decky.overrideScope (_: nprev: {
      # Health-checks the debugger and injects nothing at all while it fails.
      css-loader = nprev.css-loader.overrideAttrs (o: {
        # --replace-fail: a moved URL must break the build, not CSS Loader silently.
        postInstall =
          (o.postInstall or "")
          + ''
            substituteInPlace "$out/css_browserhook.py" \
              --replace-fail "http://127.0.0.1:8080" "http://127.0.0.1:${port}"
          '';
      });
    });
  });
}
