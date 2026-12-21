# Night light on HDR monitors: wlsunset vs hyprsunset

Question: would hyprsunset, Hyprland's own night light, tint per monitor and treat demon's HDR
monitors (DP-2, DP-3: `cm: hdr`, XBGR2101010) better than the per-monitor wlsunset of ADR 0032?
Read from source: Hyprland 0.56 (`/nix/store/v58cxc4v…-source`), hyprsunset 0.4.0.

## Findings

- **wlsunset sets the KMS gamma LUT.** Hyprland's `zwlr_gamma_control_v1` handler
  (`src/protocols/GammaControl.cpp:141-160`) hands the client's table straight to
  `output->state->setGammaLut`, the hardware LUT after composition. On an HDR output that is the
  PQ-encoded signal.
- **hyprsunset sets the KMS CTM.** It uses `hyprland_ctm_control_manager_v1`; Hyprland passes the
  matrix to `output->state->setCTM` (`src/render/Renderer.cpp:2434-2436`), also after
  composition. Its temperature matrix is diagonal (`Hyprsunset.cpp:62`), a per-channel scale of
  the encoded values, so on PQ it cuts blue luminance far more than intended, the same failure
  as a ramp.
- **hyprsunset can't be per monitor.** The protocol takes a matrix per output, but hyprsunset
  0.4.0 sends one matrix to every output (`Hyprsunset.cpp:278-285`) and has no output option.
  Hyprland admits one CTM client and blocks any other (`CTMControl.cpp:100-103`), so one
  instance per monitor isn't possible either.
- **Hyprland has no night light of its own** in 0.56 (no temperature setting in `src/`). The
  only place a tint would be HDR-correct is its colour-management shader, in linear light,
  and nothing exposes that.

## Conclusion

Neither tool tints an HDR output correctly: both scale encoded values after composition.
hyprsunset is also all-or-nothing across monitors, which loses ADR 0032's per-monitor and
game-pause behaviour. Not worth switching.

Open: how strong wlsunset's damage looks on DP-2/DP-3 at 3400 K in practice. Look after 18:00.
