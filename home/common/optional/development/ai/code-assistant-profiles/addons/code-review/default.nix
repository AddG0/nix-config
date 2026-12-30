# Code-review addon: reviewer agents, review rule and review skills.
{
  lib,
  inputs,
  ...
}: let
  cek = "${inputs.context-engineering-kit}";
  inherit (lib.custom.ai) fromClaudeAgent fromClaudeSkillFile;
in {
  programs.code-assistant-profiles.addons.code-review = {
    agents = {
      "bug-hunter" = fromClaudeAgent "${cek}/plugins/review/agents/bug-hunter.md";
      "code-quality-reviewer" = fromClaudeAgent "${cek}/plugins/review/agents/code-quality-reviewer.md";
      "contracts-reviewer" = fromClaudeAgent "${cek}/plugins/review/agents/contracts-reviewer.md";
      "historical-context-reviewer" = fromClaudeAgent "${cek}/plugins/review/agents/historical-context-reviewer.md";
      "security-auditor" = fromClaudeAgent "${cek}/plugins/review/agents/security-auditor.md";
      "test-coverage-reviewer" = fromClaudeAgent "${cek}/plugins/review/agents/test-coverage-reviewer.md";
      "shortcut-hunter".prompt.source = ./agents/shortcut-hunter.md;
      "silent-failure-hunter".prompt.source = ./agents/silent-failure-hunter.md;
      "spec-reviewer".prompt.source = ./agents/spec-reviewer.md;
    };

    rules.review.content.source = ./rules/review.md;

    skills = {
      "review-branch".prompt.source = ./skills/review-branch/prompt.md;
      "review-local-changes" = fromClaudeSkillFile "${cek}/plugins/review/skills/review-local-changes/SKILL.md";
      # Posts inline comments on the PR.
      "review-pr" = fromClaudeSkillFile "${cek}/plugins/review/skills/review-pr/SKILL.md" // {invocation.model = false;};
      # Model-invocable: glab-permissions.nix asks before every note write.
      "gitlab-mr".prompt.source = ./skills/gitlab-mr/prompt.md;
    };
  };
}
