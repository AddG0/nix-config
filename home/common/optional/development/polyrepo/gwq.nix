# gwq (git worktree manager) worktrees beside their clone, and gwadd (Alt-W) to open one in a sesh session.
{
  config,
  pkgs,
  customPkgs,
  ...
}: let
  gwadd-script = pkgs.writeShellApplication {
    name = "gwadd";
    runtimeInputs = with pkgs; [git customPkgs.gwq gawk sesh tmux];
    text = builtins.readFile ./scripts/gwadd.sh;
  };

  gwadd-zsh-completion = pkgs.writeTextFile {
    name = "gwadd-zsh-completion";
    destination = "/share/zsh/site-functions/_gwadd";
    text = builtins.readFile ./scripts/gwadd-completion.zsh;
  };

  gwadd = pkgs.symlinkJoin {
    name = "gwadd";
    paths = [gwadd-script gwadd-zsh-completion];
  };
in {
  home.packages = [customPkgs.gwq gwadd];

  # `--`, since a `=` in the path breaks JaCoCo's -javaagent:<path>=<args>; gwadd is the entrypoint since gwq drops GitLab subgroups (d-kuro/gwq#85).
  xdg.configFile."gwq/config.toml".text = ''
    [worktree]
    basedir = "${config.polyrepo.ghqRoot}"

    [naming]
    template = "{{.Host}}/{{.Owner}}/{{.Repository}}--{{.Branch}}"
  '';

  # Alt-W goes through BUFFER+accept-line so gwadd's prompt and sesh handoff run in the foreground shell.
  programs.zsh.initContent = ''
    gwq-add-fzf-widget() {
      git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
        zle -M "gwadd: not inside a git repo"
        return
      }
      local out query match branch
      out=$({
        git for-each-ref --format='%(refname:short)' refs/heads
        git for-each-ref --format='%(refname:lstrip=3)' refs/remotes
      } 2>/dev/null | grep -vx HEAD | sort -u | fzf \
        --height 40% --reverse --border --print-query \
        --prompt 'worktree branch> ' \
        --header 'enter: existing branch · type a new name to create' \
        --preview 'git log --oneline --color=always -n 20 {} 2>/dev/null || git log --oneline --color=always -n 20 origin/{} 2>/dev/null || echo "(new branch — will be created)"') || return
      query=$(head -1 <<<"$out")
      match=$(sed -n 2p <<<"$out")
      branch=''${match:-$query}
      [[ -z "$branch" ]] && return
      BUFFER="gwadd ''${(q)branch}"
      zle accept-line
    }
    zle -N gwq-add-fzf-widget
    bindkey '^[w' gwq-add-fzf-widget
  '';
}
