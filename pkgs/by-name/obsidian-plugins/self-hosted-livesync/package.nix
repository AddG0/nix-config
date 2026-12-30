# Self-hosted LiveSync, an Obsidian plugin that syncs vaults through your own server: its release files for a vault's plugins dir, held on 0.25.x.
{
  lib,
  mkPlugin,
}:
mkPlugin {
  pname = "obsidian-self-hosted-livesync";

  # Held behind 1.0.30 until the vault's other devices leave 0.25.x: LiveSync replicates only between matching majors.
  version = "0.25.65";
  repo = "vrtmrz/obsidian-livesync";
  manifestId = "obsidian-livesync";

  hashes = {
    "main.js" = "sha256-XOd8mcXoKQhlIEeX7YpES8joLDwx3TPbdYHUEBtX/xY=";
    "manifest.json" = "sha256-qjcqcA+uE/wnMO5f+o4HqwOjLooi08UhrNnxgz2e6qg=";
    "styles.css" = "sha256-4PExkKtAdimEHIjqzQ0P4AAy9Wy7L5DJjY/AU9wIlEs=";
  };

  passthru.nixUpdate.version = "skip";

  meta = {
    description = "Self-hosted live synchronisation between Obsidian vaults";
    homepage = "https://github.com/vrtmrz/obsidian-livesync";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}
