# Go toolchain, linters and GOPATH.
{
  pkgs,
  inputs,
  lib,
  ...
}: {
  programs.git.ignores = lib.custom.gitignoreFromTemplates inputs.github-gitignore-templates ["Go"];

  home.packages = with pkgs; [
    go
    (lib.hiPrio gopls) # Go language server; wins `modernize` conflict with gotools
    gotools # goimports and other official tools
    golangci-lint # runs many Go linters at once
    delve # debugger
    gomodifytags # edits struct field tags
    gotests # generates tests from source
    mockgen # mocks for Go interfaces
    gofumpt # stricter gofmt
    gopkgs # lists importable packages
    goreleaser # release automation
  ];

  home.sessionVariables = {
    GOPATH = "$HOME/go";
    GOBIN = "$HOME/go/bin";
  };

  home.sessionPath = [
    "$HOME/go/bin"
  ];

  home.activation.createGoDirs = ''
    mkdir -p $HOME/go/{bin,src,pkg}
  '';
}
