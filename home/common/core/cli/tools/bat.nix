# https://github.com/sharkdp/bat
# https://github.com/eth-p/bat-extras
{pkgs, ...}: {
  programs.bat = {
    enable = true;
    config = {
      # Show line numbers, Git modifications and file header (but no grid)
      style = "numbers,changes,header";
    };
    extraPackages = [
      pkgs.bat-extras.batdiff # Diff a file against the current git index, or display the diff between to files
      pkgs.bat-extras.batman # read manpages using bat as the formatter
      pkgs.stable.bat-extras.batgrep # search through and highlight files using ripgrep
    ];
  };
}
