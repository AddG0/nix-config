# AI tools every AI-enabled home gets.
{
  pkgs,
  customPkgs,
  lib,
  ...
}: {
  programs.zsh.shellAliases = {
    mcp-inspector = "${pkgs.nodejs}/bin/npx --yes @modelcontextprotocol/inspector";
  };

  home.packages = with pkgs;
    [
      claude-code-router # sends Claude Code requests to other models
      customPkgs.ollama-zsh-completion
      repomix # packs a repo into one file for an LLM
    ]
    ++ (lib.optionals pkgs.stdenv.hostPlatform.isLinux) [customPkgs.claude-desktop];
}
