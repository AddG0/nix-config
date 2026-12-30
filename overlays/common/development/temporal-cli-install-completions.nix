# temporal-cli (the Temporal workflow engine's CLI) prints its completions on demand but installs none, so shells never autoload them.
_: _final: prev: {
  temporal-cli = prev.temporal-cli.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or []) ++ [prev.installShellFiles];
    postInstall =
      (old.postInstall or "")
      + ''
        installShellCompletion --cmd temporal \
          --bash <($out/bin/temporal completion bash) \
          --zsh <($out/bin/temporal completion zsh) \
          --fish <($out/bin/temporal completion fish)
      '';
  });
}
