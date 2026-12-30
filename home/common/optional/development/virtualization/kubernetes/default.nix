# Kubernetes CLI tooling: wrapped kubectl with plugins, kind and cloud-shell helpers.
{pkgs, ...}: let
  # kubectl-cloud-shell script and completions
  kubectl-cloud-shell-script = pkgs.writeShellApplication {
    name = "kubectl-cloud-shell";
    runtimeInputs = [pkgs.kubectl pkgs.socat pkgs.pv pkgs.zstd];
    text = builtins.readFile ./scripts/kubectl-cloud-shell.sh;
  };

  kubectl-cloud-shell-zsh-completion = pkgs.writeTextFile {
    name = "kubectl-cloud-shell-zsh-completion";
    destination = "/share/zsh/site-functions/_kubectl-cloud-shell";
    text = builtins.readFile ./scripts/kubectl-cloud-shell-completion.zsh;
  };

  kubectl-cloud-shell-nu-completion = pkgs.writeTextFile {
    name = "kubectl-cloud-shell-nu-completion";
    destination = "/share/nushell/vendor/autoload/kubectl-cloud-shell.nu";
    text = builtins.readFile ./scripts/kubectl-cloud-shell-completion.nu;
  };

  kubectl-cloud-shell = pkgs.symlinkJoin {
    name = "kubectl-cloud-shell";
    paths = [
      kubectl-cloud-shell-script
      kubectl-cloud-shell-zsh-completion
      kubectl-cloud-shell-nu-completion
    ];
  };

  # kind-start script and completions
  kind-start-script = pkgs.writeShellApplication {
    name = "kind-start";
    runtimeInputs = [pkgs.docker pkgs.kind pkgs.kubectl pkgs.gnused];
    text = builtins.readFile ./scripts/kind-start.sh;
  };

  kind-start-zsh-completion = pkgs.writeTextFile {
    name = "kind-start-zsh-completion";
    destination = "/share/zsh/site-functions/_kind-start";
    text = builtins.readFile ./scripts/kind-start-completion.zsh;
  };

  kind-start-nu-completion = pkgs.writeTextFile {
    name = "kind-start-nu-completion";
    destination = "/share/nushell/vendor/autoload/kind-start.nu";
    text = builtins.readFile ./scripts/kind-start-completion.nu;
  };

  kind-start = pkgs.symlinkJoin {
    name = "kind-start";
    paths = [
      kind-start-script
      kind-start-zsh-completion
      kind-start-nu-completion
    ];
  };

  # kind-stop script and completions
  kind-stop-script = pkgs.writeShellApplication {
    name = "kind-stop";
    runtimeInputs = [pkgs.docker pkgs.gnused];
    text = builtins.readFile ./scripts/kind-stop.sh;
  };

  kind-stop-zsh-completion = pkgs.writeTextFile {
    name = "kind-stop-zsh-completion";
    destination = "/share/zsh/site-functions/_kind-stop";
    text = builtins.readFile ./scripts/kind-stop-completion.zsh;
  };

  kind-stop-nu-completion = pkgs.writeTextFile {
    name = "kind-stop-nu-completion";
    destination = "/share/nushell/vendor/autoload/kind-stop.nu";
    text = builtins.readFile ./scripts/kind-stop-completion.nu;
  };

  kind-stop = pkgs.symlinkJoin {
    name = "kind-stop";
    paths = [
      kind-stop-script
      kind-stop-zsh-completion
      kind-stop-nu-completion
    ];
  };

  # `kubectl btop`: btop on any container through a debug container. Named kubectl-* for plugin discovery, only on wrapped kubectl's PATH to keep it off the user's.
  kubectl-btop = pkgs.writeShellApplication {
    name = "kubectl-btop";
    runtimeInputs = [pkgs.kubectl];
    text = builtins.readFile ./scripts/kubectl-btop.sh;
  };

  # kubectl ≥ 1.26 calls this to complete `kubectl btop`.
  kubectl-complete-btop = pkgs.writeShellApplication {
    name = "kubectl_complete-btop";
    runtimeInputs = [pkgs.kubectl];
    text = builtins.readFile ./scripts/kubectl_complete-btop.sh;
  };

  klnav = pkgs.callPackage ./klnav {};

  kubectl-wrapped = pkgs.symlinkJoin {
    name = "kubectl-wrapped";
    paths = [pkgs.kubectl];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/kubectl \
        --prefix PATH : ${kubectl-btop}/bin \
        --prefix PATH : ${kubectl-complete-btop}/bin
    '';
  };
in {
  home.packages = with pkgs; [
    kubectl-wrapped
    kustomize_4
    helmfile # declares Helm releases in one file
    (pkgs.symlinkJoin {
      name = "kubernetes-helm-wrapped";
      paths = [pkgs.kubernetes-helm];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        wrapProgram $out/bin/helm \
          --set HELM_PLUGINS "${pkgs.kubernetes-helmPlugins.helm-unittest}"
      '';
    })
    kubie # per-shell kubectl context and namespace

    istioctl # Istio service mesh CLI
    argocd # Argo CD (GitOps deploys) CLI

    kind # local clusters in Docker

    stern # multi-pod log tailing

    # Custom scripts
    kubectl-cloud-shell # shell in a temporary Nix pod on the cluster
    kind-start
    kind-stop
    klnav
  ];

  programs.zsh.oh-my-zsh.plugins = [
    "helm"
    "kubectl"
  ];

  home.shellAliases = {
    k = "kubectl";
  };

  programs.nushell.extraConfig = ''
    # kubectl-cloud-shell completions
    source ${kubectl-cloud-shell}/share/nushell/vendor/autoload/kubectl-cloud-shell.nu
    # kind-start completions
    source ${kind-start}/share/nushell/vendor/autoload/kind-start.nu
    # kind-stop completions
    source ${kind-stop}/share/nushell/vendor/autoload/kind-stop.nu
  '';

  # Kind's restart policy revives clusters at boot; a user unit can't depend on docker.service, so watch its socket.
  systemd.user.paths.kind-disable-autostart = {
    Unit.Description = "Wait for docker to disable Kind container auto-start";
    Path.PathExists = "/run/docker.sock";
    Install.WantedBy = ["default.target"];
  };

  systemd.user.services.kind-disable-autostart = {
    Unit.Description = "Disable Kind container auto-start";
    Service = {
      # The socket never goes away, so without RemainAfterExit the .path retriggers until the start limit.
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = pkgs.writeShellScript "kind-disable-autostart" ''
        set -eu
        names=$(${pkgs.docker}/bin/docker ps -a \
          --filter label=io.x-k8s.kind.cluster \
          --format '{{.Names}}')
        if [ -n "$names" ]; then
          printf '%s\n' "$names" | ${pkgs.findutils}/bin/xargs \
            ${pkgs.docker}/bin/docker update --restart=no
        fi
      '';
    };
  };
}
