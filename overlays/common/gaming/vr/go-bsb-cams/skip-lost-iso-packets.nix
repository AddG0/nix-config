# go-uvc fails the whole read on one lost isochronous packet, and go-bsb-cams then reopens the cameras, dropping frames; patched in the vendored copy.
_: _final: prev: {
  addg = prev.addg.overrideScope (_: aprev: {
    go-bsb-cams = aprev.go-bsb-cams.overrideAttrs (old: {
      # buildGoModule runs this in its vendored-modules derivation, whose hash vendorHash then pins.
      modPostBuild = (old.modPostBuild or "") + "\npatch -p1 <${./patches/skip-lost-iso-packets.patch}";
      vendorHash = "sha256-lbZtRgqeXQol3upF/gv7cdn8dRDoa6YYwJ5Pfx7Aj60=";
    });
  });
}
