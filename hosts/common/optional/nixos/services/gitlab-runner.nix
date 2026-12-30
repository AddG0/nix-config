# GitLab Runner with a Docker executor that mounts the host's Nix store and daemon, so only run trusted repos; don't use Nix images, the mount hides theirs.
{
  config,
  lib,
  pkgs,
  ...
}: {
  # Required for Docker networking between containers
  boot.kernel.sysctl."net.ipv4.ip_forward" = true;
  virtualisation.docker = {
    enable = true;
    # Root in a job's container is otherwise the host's root, which nix-daemon trusts as fully as any root.
    daemon.settings.userns-remap = "dockremap";
  };
  users = {
    users.dockremap = {
      isSystemUser = true;
      group = "dockremap";
      subUidRanges = [
        {
          startUid = 2000000000;
          count = 65536;
        }
      ];
      subGidRanges = [
        {
          startGid = 2000000000;
          count = 65536;
        }
      ];
    };
    groups.dockremap = {};
  };

  # Feed gitlab-runner Prometheus metrics into the OTel collector when telemetry is on
  services.opentelemetry-collector.settings = lib.mkIf config.hostSpec.telemetry.enabled {
    receivers.prometheus.config.scrape_configs = [
      {
        job_name = "gitlab-runner";
        scrape_interval = "30s";
        static_configs = [{targets = ["127.0.0.1:9252"];}];
      }
    ];
    service.pipelines.metrics.receivers = ["prometheus"];
  };

  # Each job's nix client sends its max-jobs to the host daemon, which applies it; with no nix.conf it sends 1 and CI builds run one at a time.
  environment.etc."gitlab-runner/job-nix.conf".text = ''
    experimental-features = nix-command flakes
    max-jobs = auto
  '';

  services.gitlab-runner = {
    enable = true;
    # Max number of jobs running simultaneously across all runners
    settings.concurrent = lib.mkDefault 20;
    # Expose Prometheus metrics (jobs, durations, errors, API calls)
    settings.listen_address = "127.0.0.1:9252";

    services.nix = {
      # The default 1 bottlenecks job pickup against GitLab's long-poll; 2-4 is GitLab's advice for one runner.
      requestConcurrency = 4;

      # A hand-placed token unless the host wires one from sops.
      authenticationTokenConfigFile = lib.mkDefault "/etc/gitlab-runner/token-env";

      # Alpine is used as a minimal base
      dockerImage = "alpine:latest";

      # Jobs build through the host's nix-daemon; the store and DB are read-only.
      dockerVolumes = [
        "/nix/store:/nix/store:ro"
        "/nix/var/nix/db:/nix/var/nix/db:ro"
        "/nix/var/nix/daemon-socket:/nix/var/nix/daemon-socket:ro"
        "/etc/gitlab-runner/job-nix.conf:/etc/nix/nix.conf:ro"
        # Survives container restarts so gradle, npm etc. caches are reused across jobs.
        "/srv/gitlab-runner/cache:/cache"
        # Kept compressed blobs let a release HEAD-check layers by their compressed digest and skip re-uploads.
        "/srv/gitlab-runner/oci-cache:/oci-cache"
      ];
      # TODO: set dockerCpus and dockerMemory, so one job can't starve the host.
      dockerDisableCache = true;

      # Bootstraps nix in each job's container with store paths, so any image works; skipped for Kaniko (builds images inside a container), which would bake it into the image.
      preBuildScript = pkgs.writeScript "setup-container" ''
        # Kaniko snapshots the filesystem for image layers — skip nix setup
        # to avoid polluting the built image with nix artifacts
        if [ -f /kaniko/executor ]; then
          exit 0
        fi

        # Create required Nix directory structure — nix-daemon expects these to exist
        ${pkgs.coreutils}/bin/mkdir -p -m 0755 /nix/var/log/nix/drvs
        ${pkgs.coreutils}/bin/mkdir -p -m 0755 /nix/var/nix/gcroots
        ${pkgs.coreutils}/bin/mkdir -p -m 0755 /nix/var/nix/profiles
        ${pkgs.coreutils}/bin/mkdir -p -m 0755 /nix/var/nix/temproots
        ${pkgs.coreutils}/bin/mkdir -p -m 0755 /nix/var/nix/userpool
        ${pkgs.coreutils}/bin/mkdir -p -m 1777 /nix/var/nix/gcroots/per-user
        ${pkgs.coreutils}/bin/mkdir -p -m 1777 /nix/var/nix/profiles/per-user
        ${pkgs.coreutils}/bin/mkdir -p -m 0755 /nix/var/nix/profiles/per-user/root
        ${pkgs.coreutils}/bin/mkdir -p -m 0700 "$HOME/.nix-defexpr"

        # Source nix profile and install essential tools into the container
        . ${pkgs.nix}/etc/profile.d/nix.sh
        ${pkgs.nix}/bin/nix-env -i ${lib.concatStringsSep " " (with pkgs; [nix cacert git openssh])} > /dev/null 2>&1
      '';

      environmentVariables = {
        ENV = "/etc/profile";
        USER = "root";
        # Delegate all store operations to the host's nix-daemon via the mounted socket
        NIX_REMOTE = "daemon";
        # Enable flakes and the `nix` command (nix develop, nix build, etc.)
        NIX_CONFIG = "experimental-features = nix-command flakes";
        # Nix profiles first, then every standard FHS path so any image's tools resolve, plus /busybox for kaniko.
        PATH = "/nix/var/nix/profiles/default/bin:/nix/var/nix/profiles/default/sbin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/busybox";
        # Required for nix to verify HTTPS connections (e.g. fetching flake inputs)
        NIX_SSL_CERT_FILE = "/nix/var/nix/profiles/default/etc/ssl/certs/ca-bundle.crt";
        SSL_CERT_FILE = "/nix/var/nix/profiles/default/etc/ssl/certs/ca-bundle.crt";
      };
    };
  };

  systemd.services.gitlab-runner.serviceConfig = {
    Restart = "on-failure";
    RestartSec = "5s";
  };

  # The remapped root, uid 2000000000 (above NixOS's automatic subuid ranges), writes the caches jobs mount.
  systemd.tmpfiles.rules = [
    "d /srv/gitlab-runner/cache 0755 2000000000 2000000000 -"
    "Z /srv/gitlab-runner/cache - 2000000000 2000000000 -"
    "d /srv/gitlab-runner/oci-cache 0755 2000000000 2000000000 -"
    "Z /srv/gitlab-runner/oci-cache - 2000000000 2000000000 -"
  ];
}
