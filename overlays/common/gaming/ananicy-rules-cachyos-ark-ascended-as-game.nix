# CachyOS's rules swap ARK: Survival Ascended's two binaries, so the game itself runs SCHED_IDLE at nice 16 and its BattlEye launcher gets the Game type.
_: _final: prev: {
  ananicy-rules-cachyos = prev.ananicy-rules-cachyos.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace 00-default/Games/wine_proton/wine_proton_a.rules \
          --replace-fail '{ "name": "ArkAscended.exe", "type": "BG_CPUIO" }' '{ "name": "ArkAscended.exe", "type": "Game" }'
      '';
  });
}
