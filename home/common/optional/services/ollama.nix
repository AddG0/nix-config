{
  lib,
  pkgs,
  customPkgs,
  ...
}: {
  assertions = [(lib.hm.assertions.assertPlatform "services.ollama" pkgs lib.platforms.darwin)];

  services.ollama = {
    enable = true;
    # MLX runs Apple Silicon models about twice as fast as the llama.cpp path nixpkgs builds.
    package = customPkgs.ollama-bin;
    environmentVariables = {
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_CONTEXT_LENGTH = "65536";
    };
  };

  # home-manager runs it as Background, which macOS throttles to about a quarter of the speed.
  launchd.agents.ollama.config.ProcessType = lib.mkForce "Interactive";
}
