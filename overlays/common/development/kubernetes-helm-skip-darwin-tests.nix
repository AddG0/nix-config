# helm 4.2.0 on Darwin: nixpkgs' preBuild patches test files (dependency_build_test.go) helm 4.x removed.
_: _final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  kubernetes-helm = prev.kubernetes-helm.overrideAttrs (_old: {
    doCheck = false;
  });
}
