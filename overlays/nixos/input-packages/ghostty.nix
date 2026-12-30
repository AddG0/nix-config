# ghostty from its upstream flake; Linux-only because its darwin output has no `default` (macOS uses pkgs.ghostty-bin).
{inputs, ...}: _final: prev: {
  ghostty = inputs.ghostty.packages.${prev.stdenv.hostPlatform.system}.default;
}
