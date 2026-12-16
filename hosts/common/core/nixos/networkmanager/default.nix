# The NetworkManager daemon, patched; only the service gets it, so libnm users (Plasma, Steam) don't rebuild.
{pkgs, ...}: {
  networking.networkmanager.package = pkgs.networkmanager.overrideAttrs (old: {
    patches =
      (old.patches or [])
      ++ [
        # For remote-tv's Wi-Fi Direct discovery: NM must ingest wpa_supplicant's P2P peers; stock 1.58.0 drops them.
        ./patches/p2p-peer-poll.patch
        # FLAKE-UPDATE: drop both once NetworkManager is >= 1.60 (they landed in 1.59.2-dev).
        # A false ACD conflict with wifi up stops NM refreshing the wired address, so its route and lease lapse.
        ./patches/acd-defend-configured-addresses.patch
        # Without this, NM never logs an ACD conflict at all.
        ./patches/acd-conflict-log-ratelimit.patch
      ];
  });
}
