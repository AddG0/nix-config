# Evaluates the standalone nvim's aarch64-darwin drvPath on Linux, catching Linux-only packages packages.nix misses.
{self, ...}: {
  perSystem = {pkgs, ...}: {
    checks.nvim-aarch64-darwin-evals = pkgs.runCommandLocal "nvim-aarch64-darwin-evals" {
      # seq evaluates the derivation without building it; an unsupported platform already fails at eval.
      forced = builtins.seq self.packages.aarch64-darwin.nvim.drvPath "ok";
    } "touch $out";
  };
}
