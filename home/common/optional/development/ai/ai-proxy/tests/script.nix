{
  harness,
  pkgs,
  lib,
  ...
}: let
  mockCurl = pkgs.writeShellScriptBin "curl" ''
    printf '%s\n' "$*" >>"$CURL_LOG"
    [[ ''${CURL_RESULT:-200} != fail ]] || exit 1
    [[ -z ''${CURL_FAIL_URL:-} || $* != *"$CURL_FAIL_URL"* ]] || exit 1
    if [[ $* == *"/.well-known/openid-configuration"* ]]; then
      printf '%s' '{"token_endpoint":"https://auth.example/token"}'
      exit 0
    fi
    out=""
    while (($#)); do
      [[ $1 != -o ]] || out=$2
      shift
    done
    [[ -z $out || -z ''${CURL_BODY:-} ]] || printf '%s' "$CURL_BODY" >"$out"
    [[ -z ''${CURL_SIGNAL:-} ]] || kill -s "$CURL_SIGNAL" 0
    printf '%s' "''${CURL_RESULT:-200}"
  '';
  mockFlock = pkgs.writeShellScriptBin "flock" "exit 0";
  fakeCodex =
    pkgs.writeShellScriptBin "codex" ''
      printf '%s\n' "$@"
    ''
    // {version = "test";};
  wrapper = ready:
    import ../codex-wrapper.nix {
      inherit pkgs;
      codex = fakeCodex;
      aiProxy = pkgs.writeShellScriptBin "ai-proxy" (
        if ready
        then "exit 0"
        else "exit 1"
      );
    };
in
  harness.bats "codex-ai-proxy-fallback-test" [./ai-proxy.bats] {
    # util-linux for script, which gives ai-proxy a terminal on stdin.
    nativeBuildInputs = [pkgs.git pkgs.jq pkgs.util-linux];
    readyCodex = "${wrapper true}/bin/codex";
    unreadyCodex = "${wrapper false}/bin/codex";
    aiProxy = ../ai-proxy.sh;
    stubPath = lib.makeBinPath [mockCurl mockFlock];
  }
