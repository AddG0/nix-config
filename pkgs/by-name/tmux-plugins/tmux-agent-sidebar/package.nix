# tmux sidebar monitoring AI coding agents; one store path is the tmux rtp, the `claude --plugin-dir` root and hook.sh's bin/.
{
  lib,
  rustPlatform,
  tmuxPlugins,
  fetchFromGitHub,
  makeWrapper,
  bash,
  tmux,
  gnused,
  gawk,
  coreutils,
}: let
  version = "0.13.0";
  src = fetchFromGitHub {
    owner = "hiroppy";
    repo = "tmux-agent-sidebar";
    rev = "ae45bbae16f44c0b229913eef995065ad9969fe0";
    hash = "sha256-ZAjTaAWq7guImUD+7td88dUBQeSerVzRF7m2okdVR3w=";
  };

  bin = rustPlatform.buildRustPackage {
    pname = "tmux-agent-sidebar";
    inherit version src;
    cargoHash = "sha256-OerkrbT2O0ga47f9rIURWrLoiODGwuRgjLiG7VcbZ+c=";

    # These probe a live git repo/worktree, absent in the build sandbox.
    checkFlags = [
      "--skip=group::tests::resolve_git_info_for_real_repo"
      "--skip=group::tests::worktree_and_main_share_same_repo_root"
    ];
  };
  # mkTmuxPlugin's default omits --flake, wanting a default.nix this repo lacks; --subpackage keeps bin's cargoHash in step.
  extraPassthru = {
    inherit bin;
    updateScript = ["nix-update" "--flake" "tmux-plugins-tmux-agent-sidebar" "--subpackage" "bin"];
  };

  plugin = tmuxPlugins.mkTmuxPlugin {
    pluginName = "tmux-agent-sidebar";
    rtpFilePath = "tmux-agent-sidebar.tmux";
    inherit version src;

    nativeBuildInputs = [makeWrapper];

    # .tmux and hook.sh both want bin/tmux-agent-sidebar; only .tmux needs a PATH (bash/tmux/sed/awk), hook.sh calls the binary absolutely.
    postInstall = ''
      mkdir -p "$target/bin"
      ln -s ${bin}/bin/tmux-agent-sidebar "$target/bin/tmux-agent-sidebar"
      wrapProgram "$target/tmux-agent-sidebar.tmux" \
        --prefix PATH : ${lib.makeBinPath [bash tmux gnused gawk coreutils]}
    '';

    meta = {
      description = "Real-time tmux sidebar TUI monitoring AI coding agents across sessions";
      homepage = "https://github.com/hiroppy/tmux-agent-sidebar";
      license = lib.licenses.mit;
      platforms = lib.platforms.unix;
      mainProgram = "tmux-agent-sidebar";
    };
  };
in
  # mkTmuxPlugin shallow-merges its own `passthru` over ours, dropping them, so re-attach them to the result.
  plugin // extraPassthru // {passthru = plugin.passthru // extraPassthru;}
