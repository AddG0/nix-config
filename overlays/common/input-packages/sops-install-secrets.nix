# Decrypts each distinct file once and concurrently; serially per secret, a remote KMS cost ~18 s per activation.
{inputs, ...}: _final: prev: {
  sops-install-secrets = (import inputs.sops-nix {pkgs = prev;}).sops-install-secrets.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./sops-install-secrets-parallel-decrypt.patch];
  });
}
