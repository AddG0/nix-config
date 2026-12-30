# Rust support in nvim: rust-analyzer, rustfmt, neotest and codelldb debugging.
{
  config,
  lib,
  pkgs,
  ...
}: let
  # The debug adapter ships inside the vscode-lldb extension.
  codelldb = "${pkgs.vscode-extensions.vadimcn.vscode-lldb}/share/vscode/extensions/vadimcn.vscode-lldb/adapter/codelldb";
in
  lib.mkIf config.languages.rust.enable {
    plugins.lsp.servers.rust_analyzer = {
      enable = true;
      # rust-analyzer needs cargo + rustc on PATH to analyze projects.
      installCargo = true;
      installRustc = true;
      # inline #[cfg(test)] mods share the file they test, so no path filter reaches them
      settings.references.excludeTests = true;
    };
    plugins.conform-nvim.settings.formatters_by_ft.rust = ["rustfmt"];
    plugins.neotest.adapters.rust.enable = true;

    plugins.dap = {
      adapters.servers.codelldb = {
        port = "\${port}";
        executable = {
          command = codelldb;
          args = ["--port" "\${port}"];
        };
      };
      configurations.rust = [
        {
          name = "Launch";
          type = "codelldb";
          request = "launch";
          program.__raw = ''
            function()
              return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/target/debug/", "file")
            end
          '';
          cwd = "\${workspaceFolder}";
          stopOnEntry = false;
        }
      ];
    };
  }
