# FLAKE-UPDATE: delete this folder and its line in ../steam.nix once NVIDIA's GLX offers
# GLX_EXT_texture_from_pixmap under gamescope's Xwayland: Steam's webhelper.txt then logs "mode: OpenGL window"
# on NVIDIA without the library. Without it Steam's menus slide in over black (gamescope #2171).
#
# EGPU Buddy's library supplies that extension inside Steam's interface process only, and drops itself from
# LD_PRELOAD before a game starts. A plain function: steam.nix runs preBwrapCmds before Steam's sandbox.
{
  pkgs,
  procRoot ? "/proc",
}: let
  library = pkgs.stdenv.mkDerivation {
    pname = "egpu-steam-ui";
    version = "0-unstable-2026-11-27";

    src = pkgs.fetchFromGitHub {
      owner = "denver8989";
      repo = "EGPU-Buddy";
      rev = "b5ab5713c251051c49251dd650c8e9a86ceb5557";
      hash = "sha256-eZgQUU5bpCgBULWGA/jojaa8Fde7wr/BvPxnNyXU/dw=";
    };

    buildInputs = with pkgs; [libX11 libXdamage libXfixes libxcb libGL vulkan-headers];

    # Upstream's build.sh, minus its 32-bit stub: Steam's interface is 64-bit.
    buildPhase = ''
      runHook preBuild
      $CC -O2 -fPIC -shared -Wall -Wno-misleading-indentation -Wno-nonnull-compare -Wno-missing-braces -Wl,--as-needed \
        -o libegpu-steam-ui.so packaging/steam-ui-fix/egpu-steam-ui.c \
        -lxcb -lxcb-shm -lxcb-dri3 -lXdamage -lXfixes -lX11 -ldl -lpthread
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -Dm755 libegpu-steam-ui.so "$out/lib/libegpu-steam-ui.so"
      runHook postInstall
    '';

    meta = {
      description = "EGPU Buddy's Steam menu fix: GLX_EXT_texture_from_pixmap for Steam's interface on NVIDIA";
      homepage = "https://github.com/denver8989/EGPU-Buddy";
      license = pkgs.lib.licenses.mit;
      platforms = ["x86_64-linux"];
    };
  };
in {
  inherit library;

  # Walks up from Steam to the gamescope that started it, if any, and loads the library when that gamescope is on NVIDIA.
  preBwrapCmds = ''
    egpu_pid=$$
    while [[ $egpu_pid -gt 1 ]] && { read -r egpu_comm <"${procRoot}/$egpu_pid/comm"; } 2>/dev/null; do
      if [[ $egpu_comm == gamescope-wl ]]; then
        mapfile -d "" egpu_args <"${procRoot}/$egpu_pid/cmdline"
        for ((egpu_i = 0; egpu_i + 1 < ''${#egpu_args[@]}; egpu_i++)); do
          if [[ ''${egpu_args[egpu_i]} == --prefer-vk-device && ''${egpu_args[egpu_i + 1]} == 10de:* ]]; then
            export LD_PRELOAD=${library}/lib/libegpu-steam-ui.so''${LD_PRELOAD:+:$LD_PRELOAD} EGPU_TFP=1
          fi
        done
        break
      fi
      read -r egpu_stat <"${procRoot}/$egpu_pid/stat"
      # Field 4 is the parent; comm, in parentheses, may hold spaces.
      egpu_stat=''${egpu_stat##*) }
      egpu_pid=''${egpu_stat#* }
      egpu_pid=''${egpu_pid%% *}
    done
    unset egpu_pid egpu_comm egpu_args egpu_i egpu_stat
  '';
}
