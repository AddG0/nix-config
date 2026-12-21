{pkgs, ...}: {
  programs.jetbrains-remote = {
    enable = true;
    ides = [pkgs.intellij-idea];
  };
}
