# Worktrees land beside the clone as <clone>--<branch>, where gwq (worktree manager) and `ghq list` see them. Patched in `unwrapped`: see README.md.
# The worktreesDirectory setting can't do this: it only picks the parent of <repo>/<branch>.
_: _final: prev: let
  inherit (prev.lib) escapeShellArg;

  # Anchors carry real indentation: '' blocks strip the common indent and stop matching.
  # The full branch, not upstream's hash-shortened name, so names match gwadd's.
  worktreePathAnchor = builtins.concatStringsSep "\n" [
    "      // Resolve sub/.. before taking the basename."
    "      const repoName = path.basename(path.resolve(input.cwd));"
    "      const parentDir = resolveWorktreesDirectory("
    "        options?.worktreesDirectory ?? \"\","
    "        worktreesDir,"
    "        path,"
    "        yield* HostProcess.HomeDirectory,"
    "      );"
    "      if (parentDir === null) {"
    "        return yield* new GitCommandError({"
    "          operation: \"GitVcsDriver.createWorktree\","
    "          command: \"git worktree add\","
    "          cwd: input.cwd,"
    "          detail: `The worktree location \"\${options?.worktreesDirectory}\" must be an absolute folder on this machine, not a drive root. Change it in Settings → Worktrees.`,"
    "        });"
    "      }"
    "      const identity = `\${yield* resolveCommonDir}\\0\${targetBranch}`;"
    "      const hash = yield* digest.digest(Digest.sha256, new TextEncoder().encode(identity));"
    "      // UTF-8 bytes bound UTF-16 length too, leaving room for files on Windows."
    "      let prefix = \"\";"
    "      for (const character of targetBranch.replace(/\\//g, \"-\")) {"
    "        if (Buffer.byteLength(prefix + character) > 23) break;"
    "        prefix += character;"
    "      }"
    "      const basePath = path.join(parentDir, repoName, `\${prefix}-\${Hex.encode(hash).slice(0, 16)}`);"
    "      return basePath;"
  ];
  # Mirrors upstream's invalidateStatusStaticCaches; the cwd fallback keeps a failed resolve from soft-deleting the thread.
  worktreePathPatch = builtins.concatStringsSep "\n" [
    "      const repositoryPaths = yield* resolveRepositoryPaths(input.cwd).pipe("
    "        Effect.catchTags({ GitCommandError: () => Effect.succeed(null) }),"
    "      );"
    "      const primaryWorktree ="
    "        repositoryPaths && path.basename(repositoryPaths.gitCommonDir) === \".git\""
    "          ? path.dirname(repositoryPaths.gitCommonDir)"
    "          : path.resolve(input.cwd);"
    "      return `\${primaryWorktree}--\${targetBranch.replace(/\\//g, \"-\")}`;"
  ];
in {
  t3code = prev.t3code.override {
    t3code-unwrapped = prev.t3code.unwrapped.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          substituteInPlace apps/server/src/vcs/GitVcsDriverCore.ts \
            --replace-fail ${escapeShellArg worktreePathAnchor} ${escapeShellArg worktreePathPatch}
        '';
    });
    # Pinned to avoid a Rust rebuild for an identical binary.
    t3code-resource-monitor = prev.t3code.resourceMonitor;
  };
}
