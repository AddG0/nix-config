{lib, ...}: let
  frontmatter = import ./frontmatter.nix {inherit lib;};

  # by-name for modules: a .nix file or a dir with default.nix is a leaf (its path); any other dir is a namespace; `_*` and tests/ are private.
  moduleTree = dir:
    lib.mapAttrs' (name: type: let
      path = dir + "/${name}";
    in
      lib.nameValuePair (lib.removeSuffix ".nix" name) (
        if type == "directory" && !builtins.pathExists (path + "/default.nix")
        then moduleTree path
        else path
      ))
    (lib.filterAttrs (name: type:
        !(lib.hasPrefix "_" name)
        && ((type == "directory" && name != "tests") || (lib.hasSuffix ".nix" name && name != "default.nix")))
      (builtins.readDir dir));

  # Every home/<user>/common/optional besides home/common is that user's tree, found by its folder.
  userTrees = lib.mapAttrs (name: _: ../home + "/${name}/common/optional") (lib.filterAttrs (name: type:
      type == "directory" && name != "common" && builtins.pathExists (../home + "/${name}/common/optional"))
    (builtins.readDir ../home));

  trees =
    {
      hosts = ../hosts/common/optional;
      home = ../home/common/optional;
    }
    // userTrees;

  optional = lib.mapAttrs (_: moduleTree) trees;

  # `_suites.nix` sits in the namespace holding its members; each returns `{ <suite>.<nixos|home> = [...]; }`.
  suiteFiles = dir: let
    entries = builtins.readDir dir;
  in
    lib.optional (entries ? "_suites.nix") (dir + "/_suites.nix")
    ++ lib.concatLists (lib.mapAttrsToList (name: type:
        lib.optionals (type == "directory" && !lib.hasPrefix "_" name && !builtins.pathExists (dir + "/${name}/default.nix"))
        (suiteFiles (dir + "/${name}")))
      entries);

  mergeSuites = acc: file:
    acc
    // lib.mapAttrs (name: halves: let
      prev = acc.${name} or {};
      prevUsers = prev.users or {};
      users = halves.users or {};
      dup =
        builtins.attrNames (builtins.intersectAttrs (removeAttrs prev ["users"]) (removeAttrs halves ["users"]))
        ++ map (user: "users.${user}") (builtins.attrNames (builtins.intersectAttrs prevUsers users));
    in
      if dup != []
      then throw "suite ${name}: ${lib.concatStringsSep ", " dup} defined in more than one _suites.nix"
      else prev // halves // lib.optionalAttrs (prevUsers != {} || users != {}) {users = prevUsers // users;})
    file;

  # Trees shared by every host and user; any other tree holds one user's modules.
  sharedTrees = ["hosts" "home"];

  # A user tree's `home` halves are that user's alone, so they land under `users.<tree>`.
  halvesFrom = tree: file:
    if builtins.elem tree sharedTrees
    then file
    else
      lib.mapAttrs (name: halves:
        lib.throwIf (builtins.attrNames halves != ["home"])
        "suite ${name}: user tree ${tree} declares only `home` halves, got ${lib.concatStringsSep ", " (builtins.attrNames halves)}"
        {users.${tree} = halves.home;})
      file;

  # decls: one `{tree; declare}` per `_suites.nix`, `declare` being the imported file.
  suitesFromDeclarations = optional: decls:
    lib.fix (self:
      builtins.foldl' mergeSuites {} (map (d:
          halvesFrom d.tree (d.declare {
            inherit optional;
            suites = self;
          }))
        decls));

  suites = suitesFromDeclarations optional (lib.concatLists (lib.mapAttrsToList (tree: dir:
      map (f: {
        inherit tree;
        declare = import f;
      }) (suiteFiles dir))
    trees));

  treeOf = hostSpec: user:
    if user == hostSpec.primaryUsername
    then "primary"
    else user;

  # A namespace holding `core` imports as that core; a leaf brings its namespace's core and the
  # leaf at its place, each from both the shared home tree and the user's tree.
  withUserExtras = optional: tree: imports: let
    roots = lib.filterAttrs (_: root: root != null) {
      inherit (trees) home;
      ${tree} = trees.${tree} or null;
    };
    asModule = m:
      if builtins.isAttrs m && builtins.isPath (m.core or null)
      then m.core
      else m;
    placeOf = m:
      lib.findFirst (place: place != null) null (lib.mapAttrsToList (_: root: let
          prefix = toString root + "/";
        in
          if builtins.isPath m && lib.hasPrefix prefix (toString m)
          then lib.splitString "/" (lib.removeSuffix ".nix" (lib.removePrefix prefix (toString m)))
          else null)
        roots);
    leavesAt = place: lib.filter builtins.isPath (map (name: lib.attrByPath place null optional.${name}) (builtins.attrNames roots));
    extrasOf = m: let
      place = placeOf m;
    in
      lib.optionals (place != null) (leavesAt place ++ leavesAt (lib.init place ++ ["core"]));
    modules = map asModule imports;
  in
    lib.unique (modules ++ lib.concatMap extrasOf modules);
in {
  inherit optional suites suitesFromDeclarations;

  withUserExtras = withUserExtras optional;

  # The tree holding a user's own modules: `primary` for the host's primary user, else their name.
  inherit treeOf;

  # A user's home file as a module, its imports gaining that user tree's extras (withUserExtras).
  importUserHome = tree: file: let
    module = import file;
    # `key` keeps the module where importing the path itself would put it.
    expand = m:
      m
      // {
        _file = toString file;
        key = toString file;
      }
      // lib.optionalAttrs (m ? imports) {imports = withUserExtras optional tree (lib.flatten m.imports);};
  in
    if builtins.isFunction module
    then lib.mirrorFunctionArgs module (args: expand (module args))
    else expand module;

  # A host import for a suite: its nixos half, its home half for every hostSpec user, and each user
  # tree's half for that user. `primary` names a role (hostSpec.primaryUsername); any other tree
  # names a user, and is skipped on hosts without that user so it can't conjure a home for one.
  useSuite = suite:
    (suite.nixos or [])
    ++ lib.optional (suite ? home || suite ? users) ({config, ...}: let
      others = lib.filterAttrs (tree: _: tree != "primary" && config.users.users ? ${tree}) (suite.users or {});
      # A tree named after the primary user adds to that user's imports rather than replacing them.
      byUser = lib.zipAttrs (map (user: {${user} = suite.home or [];}) config.hostSpec.users
        ++ [{${config.hostSpec.primaryUsername} = suite.users.primary or [];}]
        ++ lib.mapAttrsToList (tree: modules: {${tree} = modules;}) others);
    in {
      home-manager.users =
        lib.mapAttrs (user: lists: {
          imports = withUserExtras optional (treeOf config.hostSpec user) (lib.concatLists lists);
        })
        byUser;
    });

  # home-manager activation text (uses its `run`) that installs a darwin
  # LaunchAgent by hand (a launchd.agents gui-domain bootstrap fails headless).
  # It reloads only when the plist changed: each re-registration raises macOS's
  # "Background Items Added" alert.
  darwinGuiAgentActivation = {
    label,
    plist,
    rerunOnSwitch ? false,
  }: ''
    (
      dst="$HOME/Library/LaunchAgents/${label}.plist"
      changed=
      if ! cmp -s ${plist} "$dst"; then
        run install -Dm444 -T ${plist} "$dst"
        changed=1
      fi
      if /bin/launchctl print "gui/$UID" >/dev/null 2>&1; then
        loaded=
        if /bin/launchctl print "gui/$UID/${label}" >/dev/null 2>&1; then loaded=1; fi
        if [ -n "$changed" ] || [ -z "$loaded" ]; then
          if [ -n "$loaded" ]; then run /bin/launchctl bootout --wait "gui/$UID/${label}"; fi
          run /bin/launchctl bootstrap "gui/$UID" "$dst"
        ${lib.optionalString rerunOnSwitch ''
      else
        run /bin/launchctl kickstart -k "gui/$UID/${label}"''}
        fi
      fi
    )
  '';

  # genK3sAgentModule = import ./genK3sAgentModule.nix;
  # genK3sServerModule = import ./genK3sServerModule.nix;

  inherit frontmatter;
  mkHookSchema = import ./hook-schema.nix {inherit lib;};
  mkJsonSettingsMerge = import ./json-settings-merge {inherit lib;};
  colors = import ./colors.nix {inherit lib;};
  hyprland = import ./hyprland.nix {inherit lib;};
  inherit (import ./eqFilterGraph.nix {inherit lib;}) eqShapes mkEqFilterGraph;
  ai = import ./ai {
    inherit frontmatter lib;
  };

  # Ethernet and Wi-Fi by iptables wildcard: the LAN, leaving out tailscale0, VPN tunnels and container bridges.
  lanInterfaces = ["en+" "wl+"];

  # use path relative to the root of the project
  relativeToRoot = lib.path.append ../.;
  relativeToHome = lib.path.append ../home;
  relativeToHosts = lib.path.append ../hosts;

  # Generate a network connectivity check function for shell scripts
  # Usage in writeShellScript: ${lib.custom.mkNetworkWaitScript { pkgs = pkgs; host = "github.com"; }}
  # Usage in writeShellApplication: ${lib.custom.mkNetworkWaitScript { host = "github.com"; }} (ping is in runtimeInputs)
  mkNetworkWaitScript = {
    pkgs ? null, # Required for writeShellScript, optional for writeShellApplication
    host ? "1.1.1.1", # Cloudflare DNS - reliable default
    maxAttempts ? 30,
    waitSeconds ? 2,
  }: let
    pingCmd =
      if pkgs != null
      then "${pkgs.iputils}/bin/ping"
      else "ping";
  in ''
    wait_for_network() {
      local max_attempts=${toString maxAttempts}
      local attempt=1

      while [ $attempt -le $max_attempts ]; do
        if ${pingCmd} -c 1 -W 2 ${host} >/dev/null 2>&1; then
          log "Network connectivity confirmed (reached ${host})"
          return 0
        fi
        log "Waiting for network connectivity (attempt $attempt/$max_attempts)..."
        sleep ${toString waitSeconds}
        ((attempt++))
      done

      log "ERROR: Network connectivity timeout after $max_attempts attempts"
      return 1
    }

    # Wait for network before proceeding
    wait_for_network || exit 1
  '';

  # The shim — not `source` — is what lands in each repo's .git/hooks/ at
  # clone time. Editing `source` afterward updates all repos via the shim's
  # exec indirection. Requires `init.templateDir` (set in home/common/core/git.nix).
  mkGitTemplateHook = {
    pkgs,
    name,
    source,
  }: let
    # git's templateDir copy preserves symlinks, so a symlinked shim would
    # capture a per-generation store path that dangles after nix GC. A real
    # file with a stable ~/.config exec target survives.
    shim = pkgs.writeText "${name}-shim" ''
      #!/bin/sh
      exec "''${XDG_CONFIG_HOME:-$HOME/.config}/git/hooks/${name}" "$@"
    '';
  in {
    xdg.configFile."git/hooks/${name}" = {
      inherit source;
      executable = true;
    };

    # Written via activation, not xdg.configFile, which would symlink it.
    home.activation."gitTemplateHook-${name}" = {
      after = ["writeBoundary"];
      before = [];
      data = ''
        run mkdir -p "''${XDG_CONFIG_HOME:-$HOME/.config}/git/template/hooks"
        run ${pkgs.coreutils}/bin/install -m755 ${shim} \
          "''${XDG_CONFIG_HOME:-$HOME/.config}/git/template/hooks/${name}"
      '';
    };
  };

  # Resolve one or more template names from a gitignore source tree (e.g. the
  # github/gitignore repo as a flake input) into a flat list of ignore lines
  # suitable for home-manager's `programs.git.ignores`.
  # Usage: gitignoreFromTemplates inputs.github-gitignore-templates ["Nix" "Global/Agents"]
  gitignoreFromTemplates = source: names:
    lib.concatMap (name:
      lib.filter (s: s != "") (lib.splitString "\n" (builtins.readFile
          "${source}/${name}.gitignore")))
    names;

  scanPaths = path:
    map (f: (path + "/${f}")) (
      builtins.attrNames (
        lib.attrsets.filterAttrs (
          path: _type:
            (_type == "directory" && path != "darwin" && path != "nixos") # include directories except darwin/nixos
            || (
              path
              != "default.nix" # ignore default.nix
              && (lib.strings.hasSuffix ".nix" path) # include .nix files
            )
        ) (builtins.readDir path)
      )
    );

  scanPackages = path:
    map (f: (path + "/${f}")) (
      builtins.attrNames (
        lib.attrsets.filterAttrs (
          path: _type: (_type == "directory" && path != "darwin" && path != "nixos") # include directories except darwin/nixos
        ) (builtins.readDir path)
      )
    );
}
