# fzf-git: key bindings that fuzzy-pick git objects onto the command line.
{pkgs, ...}: {
  # CTRL-G then CTRL-F files, B branches, T tags, R remotes, H hashes, S stashes, L reflogs, W worktrees, E refs.
  home.packages = [pkgs.fzf-git-sh];

  programs.zsh.initContent = ''
    source ${pkgs.fzf-git-sh}/share/fzf-git-sh/fzf-git.sh
  '';
}
