{
  config,
  inputs,
  lib,
  pkgs,
  hostSpec,
  ...
}: let
  inherit (config.programs.code-assistant-profiles) addons;
  # The hostSpec specialArg, since imports resolve before config; jira's Atlassian credentials are sops secrets.
  withJira = !hostSpec.disableSops;
  # jdtls derives its workspace from sha1(basename(cwd)), so a bare launch shares
  # nvim's Eclipse workspace and the two corrupt each other's index. Without the
  # lombok agent, generated members read as errors.
  jdtlsForClaude = pkgs.writeShellScriptBin "jdtls-claude" ''
    data="''${XDG_CACHE_HOME:-$HOME/.cache}/jdtls-claude/$(printf %s "$PWD" | ${pkgs.coreutils}/bin/sha1sum | ${pkgs.coreutils}/bin/cut -d' ' -f1)"
    exec ${pkgs.jdt-language-server}/bin/jdtls -data "$data" \
      --jvm-arg=-javaagent:${pkgs.lombok.src} "$@"
  '';
in {
  imports = lib.flatten [
    (lib.custom.scanPaths ./addons)
    inputs.nix-secrets.homeModules.code-assistant
    (lib.optional withJira "${inputs.ai-toolkit}/home/claude-code/addons/jira")
  ];

  programs.code-assistant-profiles = {
    enable = true;
    defaultProfile = "default";

    # claude-code is the default target and runs Opus 5 at 1M, so the skill
    # listing gets 1% of that, not of the 200K the module assumes by default.
    budgets.contextWindow = 1000000;

    baseConfig = {
      lspServers = {
        rust = {
          command = "${pkgs.rust-analyzer}/bin/rust-analyzer";
          extensionToLanguage = {".rs" = "rust";};
        };
        typescript = {
          command = "${pkgs.typescript-language-server}/bin/typescript-language-server";
          args = ["--stdio"];
          extensionToLanguage = {
            ".ts" = "typescript";
            ".tsx" = "typescriptreact";
            ".js" = "javascript";
            ".jsx" = "javascriptreact";
            ".mts" = "typescript";
            ".cts" = "typescript";
            ".mjs" = "javascript";
            ".cjs" = "javascript";
          };
        };
        java = {
          command = lib.getExe jdtlsForClaude;
          extensionToLanguage = {".java" = "java";};
          extra.claude-code.startupTimeout = 120000;
        };
      };

      instructions.text = ''
        The user is ${hostSpec.userPreferredName}; use that name when a file or message refers to them.
        Proactively invoke available skills when relevant.
        Prefer `-C`/path args over `cd &&` (e.g. `git -C /path status`, `nix develop /path`).
      '';
    };

    profiles.default = {
      description = "Everyday development";
      include = with addons;
        [
          git
          nix
          context7
          code-review
          code-standards
          documentation
          architecture
          design-notes
          tmux-dev
          crash-capture
          archify
          i-have-adhd
          blind-choices
          code-assistant-configurator
          handoff
          mattpocock-skills
          teach
        ]
        ++ lib.optional withJira jira;

      skills."frontend-design" =
        lib.custom.ai.fromClaudeSkillDir {
          inherit pkgs;
          source = "${inputs.claude-plugins-official}/plugins/frontend-design/skills/frontend-design";
        }
        // {description = "Guides distinctive visual design when building or reshaping UI: aesthetic direction, typography, and choices that avoid templated defaults. Use when designing how a page, component or app looks.";};

      commands = {
        "fix-tests".content.source = ./commands/fix-tests.md;
        "explore-codebase".content.source = ./commands/explore-codebase.md;
      };

      agents = {
        "graphrag-specialist" = lib.custom.ai.fromClaudeAgent "${inputs.claude-code-skills-collection}/agents/graphrag-specialist.md";
        "deep-research-agent".prompt.source = ./agents/deep-research.md;
      };

      rules = {
        investigation.content.text = ''
          Read-only diagnostics — `git log`/`diff`, `kubectl get`/`describe`/`logs`, `curl`, `nix eval` — are never risky, so run them without asking. When a check surfaces a problem, chase it to root cause instead of reporting status and asking whether to look into it. "Check it" means check and diagnose; asking twice means go deeper, not print the same output again.

          Ground causal claims in something you actually gathered — a command you ran, a file you read, docs you fetched. A hypothesis is worth less than the cheapest command that would disprove it, so run that command before you explain the theory or act on it, and don't edit code to fix a cause you haven't confirmed. Keep verified findings and guesses distinguishable, and treat "I don't know yet, here's what would settle it" as a complete answer. A confident wrong diagnosis costs far more to unwind than the check would have cost to run.
        '';

        repos.content.text = ''
          Repo layout — resolve paths yourself instead of asking where a repo is.

          - ghq root is `~/Projects/code`; clones sit at `<host>/<owner…>/<repo>`, with GitLab subgroups fully nested (`gitlab.com/<group>/<subgroup…>/<repo>`).
          - `ghq list <substring>` finds a repo among ~360 clones; `-p` prints absolute paths, `-e` matches exactly. `ghq get <url|owner/repo>` clones a missing one.
          - Work clones sit under `gitlab.com/ShipperHQ/…`, but their stored remote is `git@gitlab-work:…` — an ssh alias, not a resolvable hostname. Derive web and clone URLs from the ghq path, or map the alias back to `gitlab.com`; `insteadOf` rewrites only at transport time, so the alias stays in `.git/config`.
          - Worktrees are siblings of their clone with a `--<branch>` suffix and show up in `ghq list`; `gwq list` shows only worktrees.
          - Create a worktree with `cd <clone> && gwadd --no-session [-b] <branch>` (`-b` for a new branch from the clone's checkout, else it prompts), never `git worktree add`: a branch started from a remote branch tracks it, so `git push` refuses. gwadd leaves a new branch without upstream; the first push creates `origin/<branch>`.
          - To start a new branch from the upstream default branch, whatever the repo calls it: `git fetch origin && git branch --no-track <branch> origin/HEAD`, then `gwadd --no-session <branch>`. For any other base, name it in place of `origin/HEAD`.
          - `~/nix-config` lives outside the ghq root.
        '';

        scratch.content.text = ''
          Scratch projects are local git repos at `scratch/<name>` under the ghq root, shown by `ghq list` as `scratch/<name>`. `scratch <name>` creates one (mkdir, `git init`, prints the path; the zsh wrapper also cds), `scratch -l` lists them. They stay local: never add a remote or push one.

          Use one for anything that belongs to no existing repo; a change to an existing repo is a branch or worktree there. Create one yourself when work needs a home, and tell the user the path.
        '';

        "multi-agent".content.text = ''
          `Agent` and `TaskCreate`/`TaskUpdate` are easy to conflate and their parameters are not interchangeable: `Agent` spawns a subagent and takes `prompt`/`subagent_type`, while the Task tools manage the visible task list and take `subject`/`description`. Mixing them fails validation.

          `Monitor` and `SendMessage` are the deferred tools that actually bite here — load the schema with `ToolSearch` before the first call rather than after the failure.
        '';
      };
    };

    profiles.google-workspace = {
      description = "Default with Google Workspace (Gmail, Sheets, Drive, Calendar, Docs)";
      extends = "default";
      include = [addons.google-workspace];
    };

    profiles.grafana = {
      description = "Default with Grafana";
      extends = "default";
      include = [addons.grafana];
    };

    profiles.ops = {
      description = "Operations and monitoring";
      extends = "grafana";
      instructions.text = "Focus on operations, monitoring, and incidents. Use PromQL for Prometheus and LogQL for Loki.";
    };

    profiles.playwright = {
      description = "Default with Playwright browser automation";
      extends = "default";
      include = [addons.browser-mcp];
    };
  };
}
