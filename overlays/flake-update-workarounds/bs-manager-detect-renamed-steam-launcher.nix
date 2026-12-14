# BSManager waits 60 s on every launch: Steam's runtime helper is now x86_64-linux-gnu-srt-launcher-service,
# and 1.6.0 only looks for steam-runtime-launcher-service. Port of github.com/Zagrios/bs-manager/pull/1164.
# CHECK-RUNTIME: upstream is fixed when src/main/services/steam.service.ts stops matching only "steam-runtime-launcher-service".
_: _final: prev: {
  bs-manager = prev.bs-manager.overrideAttrs (old: {
    patches = (old.patches or []) ++ [./bs-manager-detect-renamed-steam-launcher.patch];
  });
}
