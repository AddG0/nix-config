# Pauses Safe Eyes while a screen is shared through PipeWire.
{
  lib,
  pkgs,
  ...
}:
(import ./mk-guard.nix {inherit lib pkgs;}).mkGuard {
  name = "screenshare";
  description = "Disable Safe Eyes while a screen is being shared via pipewire";
  runtimeInputs = with pkgs; [pipewire jq gnugrep];

  # Any Stream/Input/Video portal client counts, except the always-on gpu-screen-recorder.
  conditionFn = ''
    condition_active() {
      local count
      count=$(pw-dump 2>/dev/null \
        | jq '[
            .[]
            | select(.info.props["media.class"]? == "Stream/Input/Video")
            | select(
                ((.info.props["node.name"] // .info.props["application.name"] // "")
                  | test("gpu-screen-recorder|^gsr-"; "i")) | not
              )
          ] | length' 2>/dev/null) || return 1
      [ -n "$count" ] && [ "$count" -gt 0 ]
    }
  '';

  # pw-mon emits thousands of lines/sec during shares, so grep filters before bash.
  eventLoop = ''
    reconcile

    coalesce_reconcile 3 9 < <(pw-mon 2>/dev/null | grep --line-buffered -E '^(added|removed):' || true)
  '';
}
