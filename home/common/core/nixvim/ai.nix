# AI in nvim: sidekick drives the Claude Code CLI (subscription); codecompanion is chat and inline edits over the API (key from secrets/ai.nix).
{
  plugins = {
    sidekick = {
      enable = true;
      # NES (next edit suggestions) needs the Copilot LSP, which isn't run; enabling it fails a build assertion.
      settings.nes.enabled = false;
    };

    codecompanion = {
      enable = true;
      settings = {
        strategies = {
          chat.adapter = "anthropic";
          inline.adapter = "anthropic";
          cmd.adapter = "anthropic";
        };
        adapters.anthropic.__raw = ''
          function()
            return require("codecompanion.adapters").extend("anthropic", {
              schema = { model = { default = "claude-opus-4-8" } },
            })
          end
        '';
      };
    };
  };

  keymaps = [
    # sidekick
    {
      mode = "n";
      key = "<leader>aa";
      action.__raw = "function() require('sidekick.cli').toggle() end";
      options.desc = "Toggle AI CLI";
    }
    {
      mode = "n";
      key = "<leader>as";
      action.__raw = "function() require('sidekick.cli').select() end";
      options.desc = "Select AI CLI";
    }
    {
      mode = "n";
      key = "<leader>ad";
      action.__raw = "function() require('sidekick.cli').close() end";
      options.desc = "Close AI CLI";
    }
    {
      mode = "n";
      key = "<leader>ap";
      action.__raw = "function() require('sidekick.cli').prompt() end";
      options.desc = "AI prompt picker";
    }
    {
      mode = "n";
      key = "<leader>at";
      action.__raw = "function() require('sidekick.cli').send({ msg = '{this}' }) end";
      options.desc = "Send cursor context to CLI";
    }
    {
      mode = "n";
      key = "<leader>af";
      action.__raw = "function() require('sidekick.cli').send({ msg = '{file}' }) end";
      options.desc = "Send file to CLI";
    }
    {
      mode = "x";
      key = "<leader>av";
      action.__raw = "function() require('sidekick.cli').send({ msg = '{selection}' }) end";
      options.desc = "Send selection to CLI";
    }

    # codecompanion, under <leader>ac so which-key shows its own submenu
    {
      mode = ["n" "x"];
      key = "<leader>acc";
      action = "<cmd>CodeCompanionChat Toggle<cr>";
      options.desc = "Toggle chat";
    }
    {
      mode = ["n" "x"];
      key = "<leader>acx";
      action = "<cmd>CodeCompanionActions<cr>";
      options.desc = "Action palette";
    }
    # Leaves the cmdline open so you type the instruction (e.g. "refactor").
    {
      mode = ["n" "x"];
      key = "<leader>aci";
      action = ":CodeCompanion ";
      options.desc = "Inline prompt";
    }
    {
      mode = "x";
      key = "<leader>ace";
      action = "<cmd>CodeCompanionChat Add<cr>";
      options.desc = "Add selection to chat";
    }
  ];
}
