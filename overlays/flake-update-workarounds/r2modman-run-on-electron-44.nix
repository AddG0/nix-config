# Electron 45 dropped `Buffer` from sandboxed preloads; r2modman's preload calls
# Buffer.from, so mod downloads fail with "Buffer is not defined".
# CHECK-RUNTIME: drop once `grep -r Buffer.from src-electron/preload` is empty in r2modman's src, or a mod download no longer fails with "Buffer is not defined".
_: final: prev: {
  r2modman = prev.r2modman.override {electron = final.electron_44;};
}
