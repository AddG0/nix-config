{
  config,
  pkgs,
  customPkgs,
  lib,
  ...
}:
lib.mkIf config.languages.kotlin.enable {
  # JetBrains' kotlin-lsp, not fwcd's unmaintained server; a prebuilt Linux-only archive.
  plugins.lsp.servers.kotlin_lsp = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    enable = true;
    package = customPkgs.kotlin-lsp;
    cmd = ["${customPkgs.kotlin-lsp}/bin/kotlin-lsp" "--stdio"];
    filetypes = ["kotlin"];
    # It resolves dependencies only in a Gradle or Maven project opened from its root.
    rootMarkers = [
      "settings.gradle"
      "settings.gradle.kts"
      "build.gradle"
      "build.gradle.kts"
      "pom.xml"
      ".git"
    ];
  };

  # Runs Kotlin tests, which kotlin_lsp can't, and Gradle Java tests; pure Java projects run through nvim-jdtls (./java.nix).
  plugins.neotest.adapters.gradle.enable = true;
}
