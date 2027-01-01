{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  bucketName = "nix-cache-a530-nix-binary-cache";
  cachePublicKey = "personal-nix-cache:UjZ7D/QNTD8Rgihk5XdxHq2POpKlIZe3SPj8+qScv74=";

  cacheUrl = "s3://${bucketName}?endpoint=https://storage.googleapis.com&profile=personal-nix-cache&want-mass-query=true&multipart-upload=true";
  # Ranked after the free upstreams (40-42) so their hits cost no GCS egress.
  substituterUrl = "${cacheUrl}&priority=45";

  rootHome =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "/var/root"
    else "/root";
  awsCredentialsPath = "${rootHome}/.aws/credentials";

  nixCacheSops = "${inputs.nix-secrets}/global/nix-cache.yaml";

  qbh = config.services.queued-build-hook;

  # Pauses uploads exactly while GameMode has a client: idle scheduling yields CPU, not heat or uplink bandwidth.
  gamePause = pkgs.writeShellApplication {
    name = "queued-build-cache-game-pause";
    runtimeInputs = [pkgs.glib pkgs.gnugrep qbh.package];
    text = ''
      socket="${qbh.controlSocketPath}"

      game_active() {
        local out
        out=$(gdbus call --session \
          --dest com.feralinteractive.GameMode \
          --object-path /com/feralinteractive/GameMode \
          --method org.freedesktop.DBus.Properties.Get \
          com.feralinteractive.GameMode ClientCount 2>/dev/null) || return 1
        # gdbus prints the variant between angle brackets, e.g. "(<2>,)".
        [[ "$out" =~ \<([0-9]+)\> ]] && [ "''${BASH_REMATCH[1]}" -gt 0 ]
      }

      last=""
      reconcile() {
        local want
        if game_active; then want=paused; else want=running; fi
        if [ "$want" = "$last" ]; then return 0; fi
        last="$want"
        if [ "$want" = paused ]; then
          if queued-build-hook pause --socket "$socket"; then
            echo "game active — paused cache uploads"
          else
            echo "warning: failed to pause cache uploads via $socket" >&2
          fi
        else
          if queued-build-hook resume --socket "$socket"; then
            echo "no game running — resumed cache uploads"
          else
            echo "warning: failed to resume cache uploads via $socket" >&2
          fi
        fi
      }

      # Catch a game already running, then wake on ClientCount changes and on gamemoded restarts, which reset it silently.
      reconcile
      gdbus monitor --session \
        --dest com.feralinteractive.GameMode \
        --object-path /com/feralinteractive/GameMode 2>/dev/null \
        | grep --line-buffered -E 'PropertiesChanged.*ClientCount|is owned by|does not have an owner' \
        | while IFS= read -r _; do reconcile; done
    '';
  };
in {
  imports = [
    inputs.queued-build-hook.nixosModules.queued-build-hook
  ];

  # Pulls, signing and upload all authenticate with sops secrets.
  config = lib.mkIf (!config.hostSpec.disableSops) {
    sops = {
      secrets = {
        nix_cache_signing_key = {
          sopsFile = nixCacheSops;
          key = "signing_key";
        };
        nix_cache_hmac_access_key = {
          sopsFile = nixCacheSops;
          key = "hmac_access_key";
        };
        nix_cache_hmac_secret_key = {
          sopsFile = nixCacheSops;
          key = "hmac_secret_key";
        };
      };

      templates."nix-cache-aws-credentials" = {
        path = awsCredentialsPath;
        mode = "0400";
        owner = "root";
        content = ''
          [personal-nix-cache]
          aws_access_key_id = ${config.sops.placeholder.nix_cache_hmac_access_key}
          aws_secret_access_key = ${config.sops.placeholder.nix_cache_hmac_secret_key}
        '';
      };
    };

    systemd = {
      tmpfiles.rules = lib.mkIf pkgs.stdenv.hostPlatform.isLinux [
        "d ${rootHome}/.aws 0700 root root -"
      ];

      # Every user session runs one; they share the gamemode-owned control socket.
      user.services.queued-build-cache-game-pause = lib.mkIf config.programs.gamemode.enable {
        description = "Pause nix binary-cache uploads while a game is running";
        after = ["graphical-session.target"];
        partOf = ["graphical-session.target"];
        wantedBy = ["graphical-session.target"];
        serviceConfig = {
          ExecStart = lib.getExe gamePause;
          # Never leave uploads parked after logout; timeout so a daemon already gone can't stall teardown.
          ExecStopPost = "${pkgs.coreutils}/bin/timeout 8 ${lib.getExe' qbh.package "queued-build-hook"} resume --socket ${qbh.controlSocketPath}";
          # A session-bus hiccup can end gdbus monitor cleanly, which would silently stop the pause.
          Restart = "always";
          RestartSec = 5;
        };
      };
    };

    system.activationScripts.nixCacheAwsDir = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      text = ''
        mkdir -p ${rootHome}/.aws
        chmod 700 ${rootHome}/.aws
      '';
    };

    nix.settings = {
      substituters = [substituterUrl];
      trusted-public-keys = [cachePublicKey];
      # A stalled cache fetch shouldn't wedge a rebuild for the 300s default.
      stalled-download-timeout = 20;
    };

    services.queued-build-hook = {
      enable = true;
      concurrency = 1; # one nix copy at a time so xz compression doesn't peg every core
      retries = 3;
      retryIntervalSecs = 30;
      # Module defaults already yield to everything else (nice=19,
      # cpuSchedulingPolicy=idle, ioSchedulingClass=idle, cpuWeight=10,
      # ioWeight=10), so no overrides here.

      # Daemon subscribes to NetworkManager's Metered D-Bus property. Pulled
      # jobs park (queue keeps growing) until the connection is unmetered;
      # nothing dropped. No busctl polling, no dispatcher script.
      pauseOnMetered = config.networking.networkmanager.enable;

      # Control-only socket for queued-build-cache-game-pause; gamemode-owned so any gamer's session can pause.
      controlSocketPath = lib.mkIf config.programs.gamemode.enable "/var/lib/nix/queued-build-hook-control.sock";
      controlSocketGroup = lib.mkIf config.programs.gamemode.enable "gamemode";

      # Runs in the queue daemon (DynamicUser). Sign + upload — both keys arrive
      # via systemd LoadCredential so DynamicUser doesn't need filesystem access
      # to /run/secrets.
      workerScript = ''
        set -euo pipefail
        export AWS_SHARED_CREDENTIALS_FILE="$CREDENTIALS_DIRECTORY/aws-credentials"
        # -r signs the full closure, not just $OUT_PATHS — otherwise nix copy
        # uploads dependencies unsigned and substituters reject them.
        ${pkgs.nix}/bin/nix store sign --recursive \
          --key-file "$CREDENTIALS_DIRECTORY/signing-key" $OUT_PATHS
        exec ${pkgs.nix}/bin/nix copy --to "${cacheUrl}" $OUT_PATHS
      '';

      credentials = {
        # Lowercase names so the upstream module's UPPER_SNAKE auto-export skips
        # them — both are read-as-file inside workerScript, not env vars.
        aws-credentials = awsCredentialsPath;
        signing-key = config.sops.secrets.nix_cache_signing_key.path;
      };
    };
  };
}
