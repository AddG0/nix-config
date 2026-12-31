# Resolves ssh-alias remotes with `ssh -G` so MR links and the provider registry see the real host; drop once t3code resolves more than the identity key. Patched in `unwrapped`: see README.md.
_: _final: prev: let
  inherit (prev.lib) escapeShellArg;

  # Upstream resolves the alias only for the identity key; MR matching and the provider read remoteUrl.
  identityRemoteAnchor = builtins.concatStringsSep "\n" [
    "  return buildRepositoryIdentity({"
    "    ...remote,"
    "    keyUrl,"
    "    originUrl,"
  ];
  identityRemotePatch = builtins.concatStringsSep "\n" [
    "  return buildRepositoryIdentity({"
    "    ...remote,"
    "    remoteUrl: keyUrl,"
    "    keyUrl,"
    "    originUrl: originUrl === undefined ? undefined : originKeyUrl,"
  ];

  driverImportAnchor = "import * as NodeBuffer from \"node:buffer\";";
  driverImportPatch = builtins.concatStringsSep "\n" [
    driverImportAnchor
    "import * as NodeChildProcess from \"node:child_process\";"
  ];

  driverHelperAnchor = "export interface ExecuteGitInput {";
  driverHelperPatch = builtins.concatStringsSep "\n" [
    "/** `ssh -G` prints one lowercased `key value` line per resolved option. */"
    "const SSH_RESOLVED_HOSTNAME = /^hostname (\\S+)$/mu;"
    "const SCP_STYLE_REMOTE = /^([a-zA-Z0-9._-]+@)([^:/\\s]+)(:[^/\\s]+(?:\\/[^/\\s]+)+)$/u;"
    "const sshAliasHosts = new Map<string, string>();"
    ""
    "/** The hostname behind a remote's ssh alias, or the remote untouched. */"
    "function canonicalizeRemoteAliasHost(remoteUrl: string): string {"
    "  const trimmed = remoteUrl.trim();"
    "  const scp = SCP_STYLE_REMOTE.exec(trimmed);"
    "  let url: URL | null = null;"
    "  if (scp === null) {"
    "    try {"
    "      const parsed = new URL(trimmed);"
    "      if (parsed.protocol === \"ssh:\") url = parsed;"
    "    } catch {"
    "      return remoteUrl;"
    "    }"
    "  }"
    "  const alias = scp?.[2] ?? url?.hostname;"
    "  if (alias === undefined || alias.length === 0) return remoteUrl;"
    ""
    "  let hostname = sshAliasHosts.get(alias);"
    "  if (hostname === undefined) {"
    "    try {"
    "      const output = NodeChildProcess.execFileSync(\"ssh\", [\"-G\", alias], {"
    "        encoding: \"utf8\","
    "        timeout: 2000,"
    "        // `ssh -G` warns about the missing tty on stderr."
    "        stdio: [\"ignore\", \"pipe\", \"ignore\"],"
    "      });"
    "      hostname = SSH_RESOLVED_HOSTNAME.exec(output)?.[1] ?? alias;"
    "    } catch {"
    "      // No ssh, or an unresolvable alias: the remote stands as written."
    "      hostname = alias;"
    "    }"
    "    sshAliasHosts.set(alias, hostname);"
    "  }"
    "  if (hostname.toLowerCase() === alias.toLowerCase()) return remoteUrl;"
    ""
    "  if (scp !== null) return `\${scp[1]}\${hostname}\${scp[3]}`;"
    "  if (url === null) return remoteUrl;"
    "  url.hostname = hostname;"
    "  return url.toString();"
    "}"
    ""
    driverHelperAnchor
  ];

  driverRemoteAnchor = builtins.concatStringsSep "\n" [
    "            url: remote.url,"
    "            pushUrl: remote.pushUrl ? Option.some(remote.pushUrl) : Option.none(),"
  ];
  driverRemotePatch = builtins.concatStringsSep "\n" [
    "            url: canonicalizeRemoteAliasHost(remote.url),"
    "            pushUrl: remote.pushUrl"
    "              ? Option.some(canonicalizeRemoteAliasHost(remote.pushUrl))"
    "              : Option.none(),"
  ];
in {
  t3code = prev.t3code.override {
    t3code-unwrapped = prev.t3code.unwrapped.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          substituteInPlace apps/server/src/project/RepositoryIdentityResolver.ts \
            --replace-fail ${escapeShellArg identityRemoteAnchor} ${escapeShellArg identityRemotePatch}
          substituteInPlace apps/server/src/vcs/GitVcsDriver.ts \
            --replace-fail ${escapeShellArg driverImportAnchor} ${escapeShellArg driverImportPatch} \
            --replace-fail ${escapeShellArg driverHelperAnchor} ${escapeShellArg driverHelperPatch} \
            --replace-fail ${escapeShellArg driverRemoteAnchor} ${escapeShellArg driverRemotePatch}
        '';
    });
    # Pinned to avoid a Rust rebuild for an identical binary.
    t3code-resource-monitor = prev.t3code.resourceMonitor;
  };
}
