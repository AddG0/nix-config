# The option schema for `programs.claude-code-profiles`.
{
  baseDir,
  claudeSettingsHooks,
  lib,
  pkgs,
}: let
  jsonFormat = pkgs.formats.json {};

  # Submodules have no `warnings` option, so the old path is accepted silently.
  renamedHookScripts = lib.mkRenamedOptionModule ["hooks"] ["hookScripts"];

  configOptions = {
    settings = lib.mkOption {
      type = lib.types.submodule {
        freeformType = jsonFormat.type;
        options.hooks = lib.mkOption {
          type = claudeSettingsHooks.hooksType;
          default = {};
          example = lib.literalExpression ''
            {
              PreToolUse = [
                {
                  matcher = "Bash";
                  hooks = [
                    {
                      type = "command";
                      command = "''${pkgs.jq}/bin/jq -e .tool_input";
                      "if" = "Bash(git *)";
                    }
                  ];
                }
              ];
            }
          '';
          description = "Settings hook events, each a list of matcher groups. Lists from every source (baseConfig, addons, extends, the profile) are concatenated; a handler's fields are checked against its `type` and event. These apply per profile, unlike Codex hooks and opencode plugins, which every profile of their tool shares.";
        };
      };
      default = {};
      description = "Claude Code settings (theme, permissions, environment variables, etc.).";
    };

    memory = {
      text = lib.mkOption {
        type = lib.types.nullOr lib.types.lines;
        default = null;
        description = "Inline instructions for Claude, written to CLAUDE.md.";
      };

      source = lib.mkOption {
        type = lib.types.nullOr lib.types.path;
        default = null;
        description = "Path to a file containing instructions for Claude.";
      };
    };

    mcpServers = lib.mkOption {
      type = lib.types.attrsOf jsonFormat.type;
      default = {};
      description = "MCP server definitions for this configuration.";
    };

    lspServers = lib.mkOption {
      type = lib.types.attrsOf jsonFormat.type;
      default = {};
      description = "LSP server definitions for code intelligence.";
    };

    agents = lib.mkOption {
      type = lib.types.attrsOf (lib.types.either lib.types.lines lib.types.path);
      default = {};
      description = "Custom agent definitions (inline text or path to file).";
    };

    commands = lib.mkOption {
      type = lib.types.attrsOf (lib.types.either lib.types.lines lib.types.path);
      default = {};
      description = "Custom slash commands (inline text or path to file).";
    };

    hookScripts = lib.mkOption {
      type = lib.types.attrsOf lib.types.lines;
      default = {};
      description = "Executable scripts written to the profile directory's `hooks/`, for settings hooks to run.";
    };

    skills = lib.mkOption {
      type = lib.types.attrsOf (lib.types.either lib.types.lines lib.types.path);
      default = {};
      description = "Reusable skill definitions (inline text, file path, or directory).";
    };

    rules = lib.mkOption {
      type = lib.types.attrsOf (lib.types.either lib.types.lines lib.types.path);
      default = {};
      description = "Project rules that guide Claude's behavior.";
    };

    outputStyles = lib.mkOption {
      type = lib.types.attrsOf (lib.types.either lib.types.lines lib.types.path);
      default = {};
      example = lib.literalExpression ''
        {
          concise = '''
            ---
            name: Concise
            description: Short, direct responses
            keep-coding-instructions: true
            ---

            Be extremely concise. No filler words.
          ''';
          reviewer = ./output-styles/reviewer.md;
        }
      '';
      description = "Custom output style definitions (Markdown with frontmatter, inline text or path to file).";
    };

    pluginDirs = lib.mkOption {
      type = lib.types.listOf (lib.types.either lib.types.path lib.types.str);
      default = [];
      description = "Plugin directories to load via --plugin-dir.";
    };

    extraFiles = lib.mkOption {
      type = lib.types.attrsOf lib.types.attrs;
      default = {};
      example = lib.literalExpression ''
        {
          "plugins/claude-hud/config.json".source = jsonFormat.generate "hud.json" { ... };
          "some-file.txt".text = "hello";
        }
      '';
      description = "Extra files to place in the profile directory. Keys are relative paths, values are home.file-compatible attrsets ({ source = ...; } or { text = ...; }).";
    };
  };

  profileModule = {name, ...}: {
    imports = [renamedHookScripts];
    options =
      configOptions
      // {
        description = lib.mkOption {
          type = lib.types.str;
          default = "";
          example = "Everyday development";
          description = "Short description shown in shell completions.";
        };

        extends = lib.mkOption {
          type = lib.types.nullOr (lib.types.either lib.types.str (lib.types.listOf lib.types.str));
          default = null;
          example = ["default" "monitoring"];
          description = "Profile(s) to extend. Can be a single name or list of names.";
        };

        include = lib.mkOption {
          type = lib.types.listOf lib.types.attrs;
          default = [];
          description = "Addon configs (claude-code config-shape) merged into this profile. Profile-own content wins on conflicts.";
        };

        profileDir = lib.mkOption {
          type = lib.types.str;
          default = "${baseDir}/${name}";
          readOnly = true;
          description = "Configuration directory for this profile (relative to $HOME).";
        };
      };
  };
in {
  inherit configOptions profileModule;

  options.programs.claude-code-profiles = {
    enable = lib.mkEnableOption "Claude Code with profile-based configuration management";

    package = lib.mkPackageOption pkgs "claude-code" {nullable = true;};

    checkConfig = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether {option}`package` runs `claude plugin validate` on each plugin directory a profile loads (the generated LSP plugin and every store path in `pluginDirs`) while it builds. Turn off where that package cannot run on the build platform.";
    };

    wrapperPackage = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      readOnly = true;
      description = ''
        The profile-aware `claude`, for callers that must name an absolute path
        rather than resolve the command. Prefer it over {option}`package`, which
        is only what the wrapper execs: the wrapper also exports
        `CLAUDE_CONFIG_DIR` and passes the profile's `--mcp-config` and
        `--plugin-dir`. Only defined while `enable` is true, so read it behind
        that check.
      '';
    };

    captureNode = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "direct_input";
      description = ''
        PipeWire node the wrapped `claude` binds its audio capture to, via the
        PIPEWIRE_NODE environment variable. null leaves capture on the default
        source.
      '';
    };

    unsetEnv = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      example = ["ANTHROPIC_API_KEY"];
      description = ''
        Environment variables the wrapped `claude` removes before starting, for
        credentials exported elsewhere that would outrank the login Claude Code
        is configured to use.
      '';
    };

    extraPath = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [];
      description = ''
        Packages whose `bin` the wrapped `claude` puts ahead of the inherited
        PATH, so they shadow same-named commands for Claude and everything it
        spawns, without touching the user's own shell.
      '';
    };

    conditionalSettings = lib.mkOption {
      type = lib.types.nullOr (lib.types.submodule {
        options = {
          command = lib.mkOption {
            type = lib.types.str;
            description = "Shell command that exits successfully when the session settings should apply, and 1 when they should not. Exit 2 means its own config is broken, and aborts the session rather than starting it without the settings. A JSON object it prints is merged over `file`.";
          };
          file = lib.mkOption {
            type = lib.types.path;
            description = "Settings JSON passed through --settings when the command succeeds.";
          };
        };
      });
      default = null;
      description = "Settings applied to a session only when a readiness command succeeds.";
    };

    sessionAttributes = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        Shell command printing OpenTelemetry resource attributes for the
        session (`key=value` pairs joined by commas), which the wrapped
        `claude` appends to any `OTEL_RESOURCE_ATTRIBUTES` before it starts,
        since Claude Code's telemetry reads its environment before settings
        load. It runs after the conditional settings check, with
        `CLAUDE_SESSION_SETTINGS` set to `applied` or `skipped`; when it fails
        the session starts untagged, with a warning, except that exit 2 (its
        config is broken) aborts the session.
      '';
    };

    defaultProfile = lib.mkOption {
      type = lib.types.str;
      default = "default";
      description = "Profile to use when --profile is not specified.";
    };

    baseConfig = lib.mkOption {
      type = lib.types.submodule {
        imports = [renamedHookScripts];
        options = configOptions;
      };
      default = {};
      description = "Base configuration merged into all profiles.";
    };

    addons = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {
        imports = [renamedHookScripts];
        options = configOptions;
      });
      default = {};
      description = "Named, reusable claude-code config blocks that profiles can include via the `include` option.";
    };

    profiles = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule profileModule);
      default = {};
      description = "Named profile configurations.";
    };

    enableZshIntegration = lib.mkEnableOption "Zsh completions for Claude Code" // {default = false;};

    profileDefaults = lib.mkOption {
      type = lib.types.attrsOf lib.types.attrs;
      default = {};
      internal = true;
      description = "Per-profile config in the resolved shape, layered beneath baseConfig, extends and the profile itself. A name with no matching profile is ignored.";
    };

    resolved = lib.mkOption {
      type = lib.types.attrsOf lib.types.attrs;
      readOnly = true;
      internal = true;
      description = "Fully resolved profile configs (baseConfig + extends + profile). Read-only.";
    };
  };
}
