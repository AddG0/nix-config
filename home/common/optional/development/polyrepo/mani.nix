# mani, for running commands across the ghq clones, with Add's shell aliases available to its tasks.
{
  config,
  lib,
  pkgs,
  ...
}: let
  c = config.lib.stylix.colors.withHashtag;
  yaml = pkgs.formats.yaml {};

  # mani 0.32.1 ignores user-config `shell`, so aliases arrive via BASH_ENV on a wrapped binary.
  aliasLines = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (n: v: "alias ${n}=${lib.escapeShellArg v}") config.home.shellAliases
  );
  mani-aliases = pkgs.writeText "mani-aliases.bash" ''
    shopt -s expand_aliases
    ${aliasLines}
  '';
  mani = pkgs.symlinkJoin {
    name = "mani-aliased";
    paths = [pkgs.mani];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = "wrapProgram $out/bin/mani --set BASH_ENV ${mani-aliases}";
  };
in {
  home.packages = [mani];

  xdg.configFile."mani/config.yaml".source = yaml.generate "mani-config.yaml" {
    # `shell` omitted — mani ignores it in the user config (see note above).
    themes = {
      shq = {
        stream = {
          prefix = true;
          prefix_colors = [c.base0E c.base0B c.base08 c.base0D c.base0C c.base09];
          header = true;
          header_prefix = "TASK";
          header_char = "*";
        };
        table = {
          style = "rounded";
          border = {
            around = false;
            columns = true;
            header = true;
            rows = false;
          };
          header = {
            fg = c.base0E;
            attr = "bold";
          };
          title_column = {
            fg = c.base0D;
            attr = "bold";
          };
        };
        tree.style = "rounded";
      };
    };

    specs = {
      # Sequential: tasks may prompt or mutate shared state.
      default = {
        output = "stream";
        parallel = false;
        forks = 4;
        ignore_errors = false;
        ignore_non_existing = true;
        omit_empty_rows = true;
        omit_empty_columns = true;
      };
      # Opt-in for read-only ops. Reference with `spec: fast` per task.
      fast = {
        output = "stream";
        parallel = true;
        forks = 8;
        ignore_errors = true;
        ignore_non_existing = true;
        omit_empty_rows = true;
        omit_empty_columns = true;
      };
    };

    tasks = {
      # Read-only tasks fan out to every project by default.
      gst = {
        desc = "git status across all projects";
        spec = "fast";
        target = {all = true;};
        cmd = "git status -sb";
      };
      gf = {
        desc = "git fetch --prune across all projects";
        spec = "fast";
        target = {all = true;};
        cmd = "git fetch --prune";
      };
      branch = {
        desc = "current branch name (all projects)";
        spec = "fast";
        target = {all = true;};
        cmd = "git rev-parse --abbrev-ref HEAD";
      };
      # Mutating or prompting tasks have no default target, so `mr gl` alone errors.
      gl = {
        desc = "git pull --ff-only";
        cmd = "git pull --ff-only";
      };
    };
  };

  home.shellAliases = {
    mr = "mani run";
    me = "mani exec";
    ml = "mani list";
    msy = "mani sync";
  };
}
