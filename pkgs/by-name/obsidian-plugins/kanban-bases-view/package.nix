# The Kanban Bases view Obsidian plugin's release files (main.js, manifest.json, styles.css) for a vault's plugins dir.
{
  lib,
  mkPlugin,
}:
mkPlugin {
  pname = "obsidian-kanban-bases-view";
  version = "0.12.0";
  repo = "xiwcx/obsidian-bases-kanban";
  manifestId = "kanban-bases-view";

  hashes = {
    "main.js" = "sha256-CCOqtGoD8pGhHW6UtTiwNzwDKY7I2QOI8w5pSG3ndi8=";
    "manifest.json" = "sha256-NdJLBWSbVu83cJWRy0MQofcUekk1udxvuzklXTsTLpo=";
    "styles.css" = "sha256-hlJVZXYuwItMIID9CK6Uw6pKRkjosSqyo3KCcNMKyIo=";
  };

  meta = {
    description = "Kanban-style drag-and-drop custom view for Obsidian Bases";
    homepage = "https://github.com/xiwcx/obsidian-bases-kanban";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}
