# Steam's default compat tool: GE-Proton behind game-defaults, so a Proton game with no launch options still gets the listed-game chain.
# A drop-in GE-Proton tree with only `proton` replaced, so tools that read a Proton install (protontricks, RLBot, BakkesMod) still can.
{
  pkgs,
  gameDefaults,
  # GE-Proton's `proton` by the stable compatibilitytools.d path Steam would call, which Proton records in each prefix.
  geProton,
  # GE-Proton's tool tree, linked entry by entry.
  geTool,
}: let
  name = "GE-Proton-defaults";

  # Steam runs this inside its runtime container, as it would GE-Proton's own.
  launch = pkgs.writeShellScript "proton" ''
    # Only Steam's game start gets the chain: path lookups and `run` (BakkesMod's injector) go straight through.
    # A listed game's launch options already ran the chain; game-output marks that.
    if [ "''${1:-}" = waitforexitandrun ] && [ -z "''${STEAM_GAME_CHAIN:-}" ]; then
      exec ${gameDefaults} ${geProton} "$@"
    fi
    exec ${geProton} "$@"
  '';
in {
  inherit name;

  tool = pkgs.runCommand name {} ''
    mkdir "$out"
    for entry in ${geTool}/*; do
      ln -s "$entry" "$out/''${entry##*/}"
    done
    for own in proton compatibilitytool.vdf; do
      [ -e "$out/$own" ] || {
        echo "compat-tool: ${geTool} has no $own; it is not a Proton tool tree" >&2
        exit 1
      }
      rm "$out/$own"
    done
    install -m755 ${launch} "$out/proton"
    cat >"$out/compatibilitytool.vdf" <<'EOF'
    "compatibilitytools"
    {
      "compat_tools"
      {
        "${name}"
        {
          "install_path" "."
          "display_name" "GE-Proton (game defaults)"
          "from_oslist" "windows"
          "to_oslist" "linux"
        }
      }
    }
    EOF
  '';
}
