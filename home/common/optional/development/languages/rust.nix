{
  pkgs,
  inputs,
  lib,
  ...
}: {
  programs.git.ignores = lib.custom.gitignoreFromTemplates inputs.github-gitignore-templates ["Rust"];

  home.packages = with pkgs; [
    # Not rustup: it ships only shims, unusable until an imperative `rustup default`.
    (rust-bin.stable.latest.default.override {
      extensions = ["rust-src" "rust-analyzer"];
    })
    cargo-watch # reruns a cargo command on file changes
    cargo-edit # `cargo upgrade` and `cargo set-version`
    cargo-nextest # faster test runner
    cargo-llvm-cov # code coverage
    cargo-expand # shows macro-expanded code
    cargo-audit # checks Cargo.lock for known vulnerabilities
    cargo-flamegraph # profiles a binary, test or bench into a flamegraph
    bacon # background checker with a TUI
  ];
}
