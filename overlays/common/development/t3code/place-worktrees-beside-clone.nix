# Worktrees land beside the clone as <clone>--<branch>, where gwq (worktree manager) and `ghq list` see them. Patched in `unwrapped`: see README.md.
# The worktreesDirectory setting can't do this: it only picks the parent of <repo>/<branch>.
_: _final: prev: let
  inherit (prev.lib) escapeShellArg;

  # Anchors carry real indentation: '' blocks strip the common indent and stop matching.
  repoNameAnchor = "    // Resolve sub/.. before taking the basename.\n    const repoName = path.basename(path.resolve(input.cwd));\n";

  # The full branch, not upstream's hash-shortened directoryName, so names match gwadd's.
  worktreePathAnchor = "      worktreePath = path.join(parentDir, repoName, directoryName);";
  # Mirrors upstream's invalidateStatusStaticCaches; the cwd fallback keeps a failed resolve from soft-deleting the thread.
  worktreePathPatch = builtins.concatStringsSep "\n" [
    "      const repositoryPaths = yield* resolveRepositoryPaths(input.cwd).pipe("
    "        Effect.catchTags({ GitCommandError: () => Effect.succeed(null) }),"
    "      );"
    "      const primaryWorktree ="
    "        repositoryPaths && path.basename(repositoryPaths.gitCommonDir) === \".git\""
    "          ? path.dirname(repositoryPaths.gitCommonDir)"
    "          : path.resolve(input.cwd);"
    "      worktreePath = `\${primaryWorktree}--\${targetBranch.replace(/\\//g, \"-\")}`;"
  ];
in {
  t3code = prev.t3code.override {
    t3code-unwrapped = prev.t3code.unwrapped.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          substituteInPlace apps/server/src/vcs/GitVcsDriverCore.ts \
            --replace-fail ${escapeShellArg repoNameAnchor} "" \
            --replace-fail ${escapeShellArg worktreePathAnchor} ${escapeShellArg worktreePathPatch}
        '';
    });
    # Pinned to avoid a Rust rebuild for an identical binary.
    t3code-resource-monitor = prev.t3code.resourceMonitor;
  };
}
