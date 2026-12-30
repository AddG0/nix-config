# The top-level option schema for `programs.code-assistant-profiles`.
{
  lib,
  profileSchema,
}: {
  options.programs.code-assistant-profiles = {
    enable = lib.mkEnableOption "shared profile-based configuration for coding tools";

    defaultProfile = lib.mkOption {
      type = lib.types.str;
      default = "default";
      description = "Default shared profile name.";
    };

    baseConfig = lib.mkOption {
      type = lib.types.submodule {options = profileSchema.declaredProfileOptions;};
      default = {};
      description = "Shared configuration merged beneath every profile. It takes a profile's entry kinds, each entry following its file in options/ (for example options/skill.nix).";
    };

    checkConfig = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether this home's build runs each enabled tool's own validator over the assistant files the home writes (through {option}`home.checks`), so a config a tool rejects fails `home-manager switch`. Turn off where those tools cannot run on the build platform.";
    };

    defaultAgent = lib.mkOption {
      type = lib.types.nullOr (lib.types.enum ["claude-code" "codex" "opencode"]);
      default = null;
      example = "claude-code";
      description = ''
        Target whose agent `agent-run` launches when no `--agent` is given.
        Names match `targets`, and the chosen target must be enabled.
      '';
    };

    launcher = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      readOnly = true;
      description = ''
        The `agent-run` launcher. Null when no target is enabled, and null
        while `enable` is false, so a consumer can test it without also
        testing `enable`.
      '';
    };

    budgets = lib.mkOption {
      type = lib.types.submodule {
        options = {
          alwaysOn = lib.mkOption {
            type = lib.types.submodule {
              options = {
                lines = lib.mkOption {
                  type = lib.types.nullOr lib.types.int;
                  default = 200;
                  description = ''
                    Line budget for everything a session loads before its first
                    prompt: `instructions` plus every rule without `paths`.
                    Anthropic documents 200 lines as the point past which
                    adherence drops (<https://code.claude.com/docs/en/memory>).
                    Null disables the check.
                  '';
                };

                characters = lib.mkOption {
                  type = lib.types.nullOr lib.types.int;
                  default = 20000;
                  description = ''
                    Character budget over the same content, roughly 5k tokens.
                    The line budget alone under-counts prose written as long
                    unwrapped lines, which is how most rules here are written.
                    Null disables the check.
                  '';
                };
              };
            };
            default = {};
            description = "Budget for content loaded into every session up front.";
          };

          description = lib.mkOption {
            type = lib.types.submodule {
              options = {
                total = lib.mkOption {
                  type = lib.types.nullOr lib.types.int;
                  default = null;
                  example = 40000;
                  description = ''
                    Budget for all selection text in a profile combined: every
                    skill's `description` plus `whenToUse`, and every agent's
                    `description`. Claude Code preloads the lot so the model can
                    choose between them.

                    Null derives it from `contextWindow`, which is usually what
                    you want — the real limit scales with the window. Set an
                    integer to pin it, or set `contextWindow` to null to drop the
                    check entirely.
                  '';
                };

                characters = lib.mkOption {
                  type = lib.types.nullOr lib.types.int;
                  default = 1536;
                  description = ''
                    Per-entry ceiling. Claude Code truncates a single skill's
                    selection text past 1536 characters and warns at startup. This
                    is the breakage point, not the style guide — addons/CLAUDE.md
                    asks for 150 and that stays a matter for review. Null disables
                    the check.
                  '';
                };
              };
            };
            default = {};
            description = "Budget for the selection text preloaded for each skill and agent.";
          };

          contextWindow = lib.mkOption {
            type = lib.types.nullOr lib.types.int;
            default = 200000;
            example = 1000000;
            description = ''
              Context window, in tokens, of the model these profiles actually run
              against. Claude Code gives the skill listing 1% of it by default
              (`SLASH_COMMAND_TOOL_CHAR_BUDGET` overrides), which is what
              `description.total` derives from when left null. Set this to the
              window you really use — budgeting a 1M-token model as though it
              were 200K just manufactures warnings. Null drops the derived check.
            '';
          };

          enforce = lib.mkOption {
            type = lib.types.enum ["off" "warn" "error"];
            default = "warn";
            description = ''
              What exceeding a budget does. `warn` reports it and still builds,
              which suits a budget you are meant to weigh rather than obey.
            '';
          };
        };
      };
      default = {};
      description = "Context budgets, checked per resolved profile.";
    };

    addons = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {options = profileSchema.declaredProfileOptions;});
      default = {};
      description = "Named, reusable shared-profile content blocks that profiles can include via the `include` option. Each addon takes a profile's entry kinds, each entry following its file in options/ (for example options/skill.nix).";
    };

    profiles = lib.mkOption {
      type = lib.types.attrsOf profileSchema.profileType;
      default = {};
      description = ''
        Named shared profile definitions for coding tools. Each profile follows
        options/profile.nix, and each entry its kind's file there (for example
        options/skill.nix).

        Claude Code renders every profile. opencode renders only `defaultProfile`.
        Codex renders `defaultProfile` as its base config and every other profile
        as {file}`CODEX_HOME/<name>.config.toml`, selected with
        `codex --profile <name>`. That file holds only what differs from the
        default: changed MCP servers, `enabled = false` for default servers the
        profile lacks, and extra instructions and rules as `developer_instructions`.
        Skills, agents, commands and hooks stay the default profile's, and a rule
        the profile drops still loads from AGENTS.md.
      '';
    };

    targets = lib.mkOption {
      type = lib.types.submodule {
        options = {
          claude-code.enable = lib.mkEnableOption "rendering shared profiles for Claude Code (drives programs.claude-code-profiles.enable)";
          codex.enable = lib.mkEnableOption "rendering shared profiles for OpenAI Codex CLI (drives programs.codex.enable)";
          opencode.enable = lib.mkEnableOption "rendering shared profiles for opencode (drives programs.opencode.enable)";
        };
      };
      default = {};
      description = "Per-tool rendering targets. Enable each to flow shared profiles into the corresponding tool module; each target declares its own options here too.";
    };

    resolved = lib.mkOption {
      type = lib.types.attrsOf profileSchema.resolvedProfileType;
      readOnly = true;
      internal = true;
      description = "Fully resolved profile configs after applying baseConfig and extends.";
    };

    droppedFields = lib.mkOption {
      type = lib.types.attrsOf (lib.types.attrsOf (lib.types.attrsOf (lib.types.attrsOf (lib.types.listOf lib.types.str))));
      default = {};
      internal = true;
      description = "Per enabled target and profile, `<kind>.<entry>` to the fields that entry sets but the target cannot express. A field every enabled target drops is named in a warning.";
    };

    validators = lib.mkOption {
      type = lib.types.attrsOf (import ./validator.nix {inherit lib;});
      default = {};
      internal = true;
      description = "Per target, its tool's own validator over the files this home writes, run by the home's build when {option}`checkConfig` is on.";
    };

    fieldTypeProblems = lib.mkOption {
      type = lib.types.attrsOf (lib.types.listOf lib.types.str);
      readOnly = true;
      internal = true;
      description = "Per profile, the fields of the merged profile that fail their option type. Reading such a field of `resolved` throws, so a check over `resolved` runs only when the list is empty.";
    };
  };
}
