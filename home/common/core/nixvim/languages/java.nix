# Java support in nvim: nvim-jdtls with Lombok, debugging and JUnit test runs.
{
  config,
  pkgs,
  lib,
  ...
}: let
  jdtlsBin = "${pkgs.jdt-language-server}/bin/jdtls";
  javaDebug = pkgs.vscode-extensions.vscjava.vscode-java-debug;
  javaTest = pkgs.vscode-extensions.vscjava.vscode-java-test;
  # Lombok's src is the prebuilt jar; without it as -javaagent jdtls flags Lombok-generated members.
  lombokJar = pkgs.lombok.src;
  # Real GRADLE_HOME inside the nixpkgs gradle wrapper.
  gradleHome = "${pkgs.gradle}/libexec/gradle";
in
  lib.mkIf config.languages.java.enable {
    # nvim-jdtls, not lspconfig's jdtls; the debug/test bundles wire nvim-dap and JUnit.
    plugins.jdtls = {
      enable = true;
      # Its sha1() shells out to bare python3, which would shadow basedpyright's interpreter on PATH.
      package = pkgs.vimPlugins.nvim-jdtls.overrideAttrs (old: {
        postPatch =
          (old.postPatch or "")
          + ''
            substituteInPlace lua/jdtls/setup.lua \
              --replace-fail 'vim.fn.executable("python3") == 1 and "python3" or "python"' \
                '"${lib.getExe' pkgs.python3Minimal "python3"}"'
          '';
      });
      settings = {
        # Eclipse-recommended JVM tuning shortens the reindex lag on gd/grr after edits.
        cmd = [
          jdtlsBin
          "--jvm-arg=-javaagent:${lombokJar}"
          "--jvm-arg=-Xmx2g"
          "--jvm-arg=-XX:+UseParallelGC"
          "--jvm-arg=-XX:GCTimeRatio=4"
          "--jvm-arg=-XX:AdaptiveSizePolicyWeight=90"
          "--jvm-arg=-Dsun.zip.disableMemoryMapping=true"
        ];
        # These two jars aren't OSGi bundles; jdtls fails to load extension bundles on them.
        init_options.bundles.__raw = ''
          vim.tbl_filter(
            function(jar)
              return not (
                jar:find("jacocoagent.jar", 1, true)
                or jar:find("runner-jar-with-dependencies.jar", 1, true)
              )
            end,
            vim.list_extend(
              vim.fn.glob("${javaDebug}/share/vscode/extensions/vscjava.vscode-java-debug/server/com.microsoft.java.debug.plugin-*.jar", true, true),
              vim.fn.glob("${javaTest}/share/vscode/extensions/vscjava.vscode-java-test/server/*.jar", true, true)
            )
          )
        '';
        # Buildship, jdtls' Gradle importer, bundles Gradle 8.9, too old for Spring Boot 4 without this; a project wrapper still wins.
        settings.java.import.gradle = {
          home = gradleHome;
          java.home = "${pkgs.jdk21.home}";
          # Offers Gradle both JDKs as toolchains, so it need not download one.
          # Must be a list: a bare string aborts jdtls' settings parse, silently dropping later ones.
          jvmArguments = ["-Dorg.gradle.java.installations.paths=${pkgs.jdk21.home},${pkgs.jdk25.home}"];
        };
        # The "interactive" default needs a prompt UI nvim-jdtls lacks, so a dependency added later never reaches the classpath.
        settings.java.configuration.updateBuildConfiguration = "automatic";
        # Otherwise workspace/symbol returns only types, never methods.
        settings.java.symbols.includeSourceMethodDeclarations = true;
        # Drops test sources from grr (and gri/symbols); rename still covers tests.
        settings.java.search.scope = "main";
        # Independent of the jdtls server JVM, which stays jdk21.
        settings.java.configuration.runtimes = [
          {
            name = "JavaSE-25";
            path = "${pkgs.jdk25.home}";
            default = true;
          }
          {
            name = "JavaSE-21";
            path = "${pkgs.jdk21.home}";
          }
        ];
      };
    };
    # Buffer-local, so <leader>co overrides the generic one in ../lsp.nix.
    autoGroups.jdtls-keymaps.clear = true;
    autoCmd = [
      {
        event = "LspAttach";
        group = "jdtls-keymaps";
        desc = "jdtls buffer-local keymaps";
        callback.__raw = ''
          function(args)
            local client = vim.lsp.get_client_by_id(args.data.client_id)
            if not client or client.name ~= "jdtls" then return end
            local jdtls = require("jdtls")
            local function map(mode, lhs, rhs, desc)
              vim.keymap.set(mode, lhs, rhs, { buffer = args.buf, desc = desc })
            end
            map("n", "<leader>co", jdtls.organize_imports, "Organize Imports")
            map("n", "<leader>cxv", jdtls.extract_variable_all, "Extract Variable")
            map("n", "<leader>cxc", jdtls.extract_constant, "Extract Constant")
            map("n", "<leader>cgs", jdtls.super_implementation, "Goto Super")
            map("x", "<leader>cxm", function() jdtls.extract_method(true) end, "Extract Method")
            map("x", "<leader>cxv", function() jdtls.extract_variable_all(true) end, "Extract Variable")
            map("x", "<leader>cxc", function() jdtls.extract_constant(true) end, "Extract Constant")
          end
        '';
      }
    ];

    # Otherwise conform's `_` catch-all counts as a formatter and jdtls is never the fallback.
    plugins.conform-nvim.settings.formatters_by_ft.java = ["google-java-format"];

    extraPackages = [pkgs.jdk21];

    # Generated sources in build/ or target/ duplicate real symbols; ../editor.nix filters them.
    extraConfigLua = ''
      function _G.SnacksExcludeBuildOutput(item)
        return not (item.file and (item.file:find("/build/", 1, true) or item.file:find("/target/", 1, true)))
      end

      -- IntelliJ-style per-file icon in the explorer/file pickers: distinguish a
      -- class from an interface/enum/record, not just "this is a .java file".
      -- Snacks.util.icon() is purely extension-based with no per-item hook, so
      -- wrap it and special-case .java: scan for the first type-declaration
      -- keyword (best-effort regex, not a real parser — a false positive just
      -- means the wrong icon, not broken functionality) and reuse the exact
      -- icon/highlight Snacks already uses for that LSP symbol kind elsewhere
      -- (<leader>ss/sf/sc), so the explorer and symbol pickers read consistently.
      -- Cached per path; invalidated on save so edits don't need a restart.
      do
        local java_kind_cache = {}
        -- Same glyphs Snacks' own lsp_symbols picker uses for these kinds
        -- (lua/snacks/picker/config/defaults.lua's icons.kinds), copied rather
        -- than read live — that table isn't reliably reachable from here.
        local java_kind_icons = {
          Enum = " ",
          Struct = "󰆼 ", -- record
          Interface = " ",
          Class = " ",
        }

        local function classify_java(path)
          local ok, lines = pcall(vim.fn.readfile, path, "", 200)
          if not ok then
            return nil
          end
          for _, line in ipairs(lines) do
            if line:find("%f[%w]enum%f[%W]%s+%u") then
              return "Enum"
            elseif line:find("%f[%w]record%f[%W]%s+%u") then
              return "Struct"
            elseif line:find("%f[%w]interface%f[%W]%s+%u") then
              return "Interface"
            elseif line:find("%f[%w]class%f[%W]%s+%u") then
              return "Class"
            end
          end
          return nil
        end

        vim.api.nvim_create_autocmd("BufWritePost", {
          pattern = "*.java",
          callback = function(args)
            java_kind_cache[vim.api.nvim_buf_get_name(args.buf)] = nil
          end,
        })

        vim.schedule(function()
          local orig_icon = Snacks.util.icon
          Snacks.util.icon = function(name, cat, opts)
            if (cat == "file" or cat == "directory") and type(name) == "string" and name:match("%.java$") then
              if java_kind_cache[name] == nil then
                java_kind_cache[name] = classify_java(name) or false
              end
              local kind = java_kind_cache[name]
              if kind then
                return java_kind_icons[kind], "SnacksPickerIcon" .. kind
              end
            end
            return orig_icon(name, cat, opts)
          end
        end)
      end
    '';
  }
