# Drop-in nvim-web-devicons replacement with Material Design Icon glyphs —
# ships its module tree as lua/nvim-web-devicons.lua, so any plugin that does
# `require("nvim-web-devicons")` (Snacks, bufferline, lualine, ...) picks this
# up transparently once it's the only devicons-shaped plugin on the runtimepath.
{
  lib,
  vimUtils,
  fetchFromGitHub,
}:
vimUtils.buildVimPlugin {
  pname = "nvim-material-icon";
  version = "0-unstable-2026-12-17";

  src = fetchFromGitHub {
    owner = "DaikyXendo";
    repo = "nvim-material-icon";
    rev = "a8fc0bf09f09de1d081fa8cccddbd04b331b9db9";
    hash = "sha256-PwRcB24zT78Hb8i/MqpbutMg6T3zsumme7nTPZKoLPo=";
  };

  # buildVimPlugin's default check derives the module name from `pname`
  # ("nvim-material-icon"), but the plugin only exposes "nvim-web-devicons".
  doCheck = false;

  # Upstream publishes no tags or releases, so `stable` has nothing to resolve.
  passthru.nixUpdate.version = "branch";

  meta = {
    description = "Material Design Icon glyphs, as a drop-in nvim-web-devicons replacement";
    homepage = "https://github.com/DaikyXendo/nvim-material-icon";
    license = lib.licenses.mit;
  };
}
