# Grafana addon: mcp-grafana (MCP server for a Grafana instance), dashboard-builder agent and dashboard skills.
{
  pkgs,
  lib,
  ...
}: {
  programs.code-assistant-profiles.addons.grafana = {
    # Reads GRAFANA_URL and GRAFANA_SERVICE_ACCOUNT_TOKEN from env (github.com/grafana/mcp-grafana).
    mcpServers.mcp-grafana.command = "${pkgs.mcp-grafana}/bin/mcp-grafana";

    agents."grafana-dashboard-builder".prompt.source = ./agents/grafana-dashboard-builder.md;

    skills = {
      "dashboard-review" = lib.custom.ai.fromClaudeSkillDir {
        inherit pkgs;
        source = ./skills/dashboard-review;
      };
      "grafana-dashboards" = lib.custom.ai.fromClaudeSkillDir {
        inherit pkgs;
        source = ./skills/grafana-dashboards;
      };
    };
  };
}
