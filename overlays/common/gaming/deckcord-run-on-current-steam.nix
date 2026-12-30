# Deckcord (Discord as a Decky plugin) on current Steam, drop when fixed upstream: retry init before CEF is up, no hardcoded uid 1000,
# and an Open Discord button in the quick access panel, since the Steam menu item no longer injects and first login had no way in.
_: _final: prev: {
  addg = prev.addg.overrideScope (_: aprev: {
    decky = aprev.decky.overrideScope (_: nprev: {
      deckcord = nprev.deckcord.overrideAttrs (o: {
        patches = (o.patches or []) ++ [./deckcord-retry-init.patch];
        postPatch =
          (o.postPatch or "")
          + ''
            substituteInPlace dist/index.js \
              --replace-fail '"from the Steam Menu and login.")' '"from the Steam Menu and login."),window.SP_REACT.createElement("button",{onClick:()=>window.DFL.Router.Navigate("/discord"),style:{marginTop:"10px",padding:"8px",cursor:"pointer"}},"Open Discord to log in")'
            substituteInPlace main.py \
              --replace-fail 'import sys' $'import sys\nfrom os import getuid' \
              --replace-fail '"unix:path=/run/user/1000/bus"' 'f"unix:path=/run/user/{getuid()}/bus"' \
              --replace-fail '"/run/user/1000"' 'f"/run/user/{getuid()}"'
          '';
      });
    });
  });
}
