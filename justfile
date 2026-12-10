IS_DARWIN := if os() == "macos" { "true" } else { "false" }
USE_NH_DEFAULT := "true"
DEFAULT_USER := "addg"
# FLAKE-UPDATE: drop the option once colmena skips its asset-flake lock under direct eval (v0.5.0 TODO); on a dirty tree that lock fails and the relock prints every input.
COLMENA := "colmena --nix-option allow-dirty-locks true"

# default recipe to display help information
default:
  @just --list

[private]
[script]
[doc("Pull latest changes and stage all files")]
pre:
  git rev-parse --git-dir > /dev/null 2>&1 || exit 0

  git pull || true;
  git add '**/*';

[private]
[doc("Display platform-specific warning for Darwin systems")]
check-pre:
  @if {{IS_DARWIN}}; then \
    echo "$(tput setaf 3)Warning: On Darwin systems, only Darwin-specific configurations can be validated. Linux-specific packages and configurations will error out.$(tput sgr0)"; \
  fi

[private]
[doc("Update personal repositories and dependencies")]
rebuild-pre: update-personal-repos

[script]
[group('validation')]
[doc("Check flake configuration with pre-validation warnings")]
check: check-pre pre
  source scripts/helpers.sh
  start=$SECONDS status=0
  nix flake check --keep-going || status=$?
  if [ "$status" -eq 0 ]; then
    log_info "Checks passed in $(format_duration $((SECONDS - start)))"
  else
    log_error "Checks failed (exit $status) after $(format_duration $((SECONDS - start)))"
  fi
  exit "$status"

[group('validation')]
[doc("Check flake configuration with detailed trace output")]
check-trace: check-pre pre
  nix flake check --show-trace

[script]
[group('validation')]
[doc("Audit a host for Import From Derivation. Reports the first offender; fix it and re-run to surface the next.")]
check-ifd hostname=`hostname`:
  set -uo pipefail
  attr_root=$(if [ "$(uname -s)" = "Darwin" ]; then echo darwinConfigurations; else echo nixosConfigurations; fi)
  attr=".#${attr_root}.{{hostname}}.config.system.build.toplevel.drvPath"
  if output=$(nix eval --no-allow-import-from-derivation --impure --raw "$attr" 2>&1); then
    echo "$(tput setaf 2)No IFD detected$(tput sgr0)"
    exit 0
  fi
  echo "$(tput setaf 3)IFD detected:$(tput sgr0)"
  offenders=$(printf '%s\n' "$output" | grep -oE "/nix/store/[^']+\.drv" | sort -u)
  if [ -n "$offenders" ]; then
    printf '  %s\n' "$offenders"
  else
    printf '%s\n' "$output" | sed 's/^/  /'
  fi
  exit 1

[script]
[group('validation')]
[doc("Hermetic eval of a host in a clean nix container (no SSH auth, no host cache) — proves the host can be built without access to private inputs")]
check-hermetic hostname:
  set -euo pipefail
  echo "Evaluating .#nixosConfigurations.{{hostname}} in clean nixos/nix container..."
  echo "  (no SSH agent, no host /nix store — fetches only what eval actually forces)"
  echo
  docker run --rm --network=host \
    -v "{{justfile_directory()}}:/nix-config:ro" \
    nixos/nix:latest \
    sh -c '
      git config --global --add safe.directory /nix-config
      nix --extra-experimental-features "nix-command flakes" \
        eval /nix-config#nixosConfigurations.{{hostname}}.config.system.build.toplevel.drvPath
    '

alias r := rebuild

# Pass extra nix flags after `--`, e.g. `just rebuild -- --option substitute false`
# (give a hostname, or "" for the current host, before the `--`). Add
# --option eval-cache false if you end up caching a failure you can't get around.
# -u/--update-inputs is opt-in: refreshing the 7 personal inputs costs ~3.3s and, when
# one has moved, pulls upstream commits that trigger rebuilds you did not ask for.
[script]
[group('system')]
[doc("Rebuild system configuration (--boot to only set next boot, --test for temporary, --show-trace for debug, --fast to skip rebuilding nixos-rebuild, --verbose for debug output, --nom for nh's build tree, --target [user@]host to activate over ssh, -u to refresh personal flake inputs first; extra nix flags after `--`)")]
[arg("boot", long, value="boot")]
[arg("test", long, value="test")]
[arg("show-trace", long, value="true")]
[arg("fast", long, value="true")]
[arg("verbose", long, value="true")]
[arg("use-nh", long="no-nh", value="false")]
[arg("nom", long, value="true")]
[arg("update-inputs", short="u", long="update-inputs", value="true")]
[arg("target", long)]
rebuild hostname="" boot="switch" test="false" show-trace="false" fast="false" verbose="false" use-nh=USE_NH_DEFAULT nom="false" update-inputs="false" target="" *nix_args="": pre
  set -euo pipefail
  if [ "{{update-inputs}}" = "true" ]; then
    just rebuild-pre
  fi
  target="{{target}}"
  if [ -n "$target" ]; then
    case "$target" in *@*) ;; *) target="{{DEFAULT_USER}}@$target" ;; esac
    set -- -r "$target"
  fi
  USE_NH={{use-nh}} NOM={{nom}} scripts/rebuild.sh {{ if show-trace == "true" { "-t" } else { "" } }} {{ if verbose == "true" { "-v" } else { "" } }} -m {{ if test == "test" { "test" } else { boot } }} "$@" "{{hostname}}" {{ if fast == "true" { "--fast" } else { "" } }} {{nix_args}}

[script]
[group('system')]
[doc("Build the system configuration without activating it; same flags as rebuild minus --boot/--test")]
[arg("show-trace", long, value="true")]
[arg("fast", long, value="true")]
[arg("verbose", long, value="true")]
[arg("use-nh", long="no-nh", value="false")]
[arg("nom", long, value="true")]
[arg("update-inputs", short="u", long="update-inputs", value="true")]
build hostname="" show-trace="false" fast="false" verbose="false" use-nh=USE_NH_DEFAULT nom="false" update-inputs="false" *nix_args="": pre
  set -euo pipefail
  if [ "{{update-inputs}}" = "true" ]; then
    just rebuild-pre
  fi
  USE_NH={{use-nh}} NOM={{nom}} scripts/rebuild.sh {{ if show-trace == "true" { "-t" } else { "" } }} {{ if verbose == "true" { "-v" } else { "" } }} -m build "{{hostname}}" {{ if fast == "true" { "--fast" } else { "" } }} {{nix_args}}

alias hm := home

[group('system')]
[doc("Switch the standalone home-manager config for a home/primary host (defaults to the current host)")]
home hostname="$(hostname)" *nix_args="": pre
  nix run nixpkgs#nh -- home switch . -c {{hostname}} -- --accept-flake-config {{nix_args}}

[group('system')]
[doc("Rollback to previous generation or specific generation number")]
rollback generation="":
  scripts/rollback.sh {{generation}}

[group('system')]
[doc("List system generations")]
list-generations:
  nixos-rebuild list-generations

alias rf := rebuild-full

[group('system')]
[doc("Full system rebuild with validation (-u to refresh personal flake inputs first)")]
[arg("update-inputs", short="u", long="update-inputs", value="true")]
rebuild-full hostname="" update-inputs="false":
  @{{ if update-inputs == "true" { "just rebuild-pre" } else { "true" } }}
  scripts/rebuild.sh {{hostname}}
  just check

[group('maintenance')]
[confirm("This will remove all unused Nix store paths. Continue?")]
[doc("Clean up Nix store and collect garbage")]
clean:
  @find . -type l -name 'result*' -delete 2>/dev/null || true
  nix-collect-garbage
  nix-store --gc

[group('maintenance')]
[confirm("This will remove all unused Nix store paths and optimize. This may take a while. Continue?")]
[doc("Deep clean with store optimization (slower but reclaims more space)")]
clean-deep:
  @echo "Before: $(du -sh /nix/store | cut -f1)"
  @find . -type l -name 'result*' -delete 2>/dev/null || true
  nix-collect-garbage
  nix-store --gc
  @echo "Optimizing store (this will take a while)..."
  nix-store --optimize
  @echo "After: $(du -sh /nix/store | cut -f1)"

[group('maintenance')]
[doc("Visualize Nix store dependencies interactively")]
tree:
  nix-tree /run/current-system

# Debug host configuration in nix repl
[group('development')]
[doc("Debug host configuration in nix repl")]
debug hostname="$(hostname)":
  if {{IS_DARWIN}}; then \
    nix repl .#darwinConfigurations.{{hostname}}.system; \
  else \
    nix repl .#nixosConfigurations.{{hostname}}.system; \
  fi

[group('development')]
[doc("Evaluate and display configuration attributes")]
eval attr="" hostname="$(hostname)"  :
  if {{IS_DARWIN}}; then \
    nix eval .#darwinConfigurations.{{hostname}}.{{attr}} --json | jq; \
  else \
    nix eval .#nixosConfigurations.{{hostname}}.{{attr}} --json | jq; \
  fi

[group('development')]
[script]
[doc("Boot HOST's configuration in a QEMU window; --fresh discards the VM's disk first, --disk-size SIZE (e.g. 80G) grows it")]
[arg("fresh", long, value="true")]
[arg("disk-size", long)]
vm hostname fresh="false" disk-size="":
  set -euo pipefail
  img=.data/vm/{{hostname}}.qcow2
  mkdir -p .data/vm
  if [ "{{fresh}}" = "true" ]; then rm -f "$img"; fi
  size="{{disk-size}}"
  if [ -n "$size" ]; then
    if [ -e "$img" ]; then
      # qemu-img refuses to shrink; the guest's autoResize grows the filesystem on boot.
      nix shell nixpkgs#qemu-utils -c qemu-img resize "$img" "$size"
    else
      # Formatted here like the VM's own run script, which only knows the configured diskSize.
      raw=$(mktemp)
      trap 'rm -f "$raw"' EXIT
      truncate -s "$size" "$raw"
      nix shell nixpkgs#e2fsprogs -c mkfs.ext4 -q -L nixos "$raw"
      nix shell nixpkgs#qemu-utils -c qemu-img convert -f raw -O qcow2 "$raw" "$img"
    fi
  fi
  NIX_DISK_IMAGE="$img" nix run .#nixosConfigurations.{{hostname}}.config.system.build.vm

alias cs := closure

[group('development')]
[doc("Report closure size of a flake output. Optional positional top=N adds a per-path breakdown. See scripts/closure.sh for the full usage block.")]
[arg("impure", long, value="true")]
[arg("json", long, value="true")]
closure target="" top="0" impure="false" json="false":
  @scripts/closure.sh \
    {{ if impure == "true" { "--impure" } else { "" } }} \
    {{ if json == "true" { "--json" } else { "" } }} \
    --top "{{top}}" \
    "{{target}}"

alias u := update

[group('dependencies')]
[doc("Update flake inputs, then list the workarounds a bump may have made redundant")]
update *ARGS: && check-markers
  nix flake update {{ARGS}}

# docs/ and this justfile explain the convention; they carry no real markers.
[group('dependencies')]
[doc("List the `FLAKE-UPDATE:` markers to re-check after an input bump")]
check-markers:
  @rg -n '^\s*# FLAKE-UPDATE:' -g '!docs/**' || echo "no markers left"

[group('validation')]
[doc("Check which skills a Claude Code profile triggers (headless, costs tokens)")]
eval-skills profile="default":
  scripts/skill-trigger-evals.sh {{profile}}

[group('validation')]
[doc("List the private repos a host's build fetches over SSH, e.g. `just private-inputs rig-pc`")]
private-inputs host:
  @scripts/private-inputs/private-inputs.sh {{host}}

[group('system')]
[doc("Update dependencies then rebuild system")]
rebuild-update: update && rebuild

[group('dependencies')]
[doc("Update specific packages using custom script")]
update-packages *ARGS:
  @scripts/update-packages.sh {{ARGS}}

[group('dependencies')]
[doc("Check whether the flake-update workarounds still apply. Optional args filter by name, e.g. `just check-workarounds gdal`")]
check-workarounds *ARGS: && check-markers
  @scripts/check-flake-workarounds.sh {{ARGS}}

[group('dependencies')]
[doc("Build every package our overlays define or patch, as this host builds it. Optional args filter by overlay path, e.g. `just check-overlays t3code`")]
check-overlays *ARGS:
  @scripts/build-overlaid-packages.sh {{ARGS}}

[group('development')]
[doc("Show git diff excluding flake.lock")]
diff:
  git diff HEAD ':!flake.lock'

[group('development')]
[doc("List importable optional modules and suites; filter by prefix, e.g. `just optional home.development`")]
optional FILTER="":
  @scripts/list-optional.sh {{FILTER}}

[group('vscode')]
[doc("Compare VS Code extension versions between marketplace and release")]
vscode-compare:
  scripts/compare-vscode-extensions.sh

[group('vscode')]
[doc("Compare and auto-fix VS Code extensions to use best source")]
vscode-fix:
  scripts/compare-vscode-extensions.sh --fix

[group('development')]
[doc("Analyze Nix evaluation performance using trace profiling")]
profile hostname="" use-existing="y":
  scripts/analyze-trace.sh {{ if hostname != "" { hostname } else { "$(hostname)" } }} {{use-existing}}

[group('development')]
[doc("Benchmark evaluation performance between feature branch and base (defaults to main)")]
benchmark feature-branch base-branch="main" hostname="" iterations="3":
  @{{ if feature-branch == "" { error("feature-branch parameter is required") } else { "" } }}
  scripts/benchmark-eval.sh {{feature-branch}} {{base-branch}} {{ if hostname != "" { hostname } else { "$(hostname)" } }} {{iterations}}

[group('secrets')]
[doc("Generate new age encryption key")]
age-key:
  nix-shell -p age --run "age-keygen"

[group('validation')]
[doc("Scan the current system for CVEs against the NVD (pass extra args like -w whitelist.toml or --json)")]
check-cve *ARGS:
  nix run nixpkgs#vulnix -- --system {{ARGS}}

[private]
[doc("Update personal repositories and flake inputs")]
update-personal-repos:
  nix flake update nix-secrets pterodactyl-addons lumenboard-player ai-toolkit awsvpnclient-nix nitrox-nix queued-build-hook dev-cloud || true

[group('installation')]
[doc("Build NixOS image (iso, gce, amazon, etc.)")]
build-image hostname="" variant="iso":
  rm -rf result
  nixos-rebuild build-image --image-variant {{variant}} --flake .#{{ if hostname != "" { hostname } else { "$(hostname)" } }}

[group('installation')]
[doc("Build HOST's bootable image (the installer's ISO, a Raspberry Pi host's SD image) and write it to DRIVE, or a USB drive you pick")]
[script]
flash HOST DRIVE="":
  host=.#nixosConfigurations.{{HOST}}.config
  case $(nix eval --raw "$host.system.build" --apply 'b: if b ? sdImage then "sdImage" else if b ? isoImage then "isoImage" else ""') in
  sdImage)
    nix build "$host.system.build.sdImage" -o result-flash
    scripts/write-image.sh result-flash/sd-image/*.img.zst {{DRIVE}}
    # The card boots with a new host key, so ssh and colmena would refuse the old one.
    target=$(nix eval --raw "$host.hostSpec.colmena.targetHost")
    ssh-keygen -R "${target:-{{HOST}}}"
    ;;
  isoImage)
    nix build "$host.system.build.isoImage" -o result-flash
    scripts/write-image.sh result-flash/iso/*.iso {{DRIVE}}
    ;;
  *)
    echo "{{HOST}} has no SD image or ISO to flash; a Pi host imports hardware.raspberry-pi-4." >&2
    exit 1
    ;;
  esac

[group('installation')]
[doc("Install HOST onto a machine booted from the installer stick at IP")]
[positional-arguments]
bootstrap HOST IP *ARGS:
  scripts/bootstrap/bootstrap-nixos.sh "$@"

[group('deployment')]
[doc("Sync configuration to remote host")]
sync HOST USER=DEFAULT_USER:
  @{{ if HOST == "" { error("HOST parameter is required") } else { "" } }}
  rsync -av --filter=':- .gitignore' --exclude-from=.git/info/exclude --exclude='.git' -e "ssh -l {{USER}}" . {{USER}}@{{HOST}}:nix-config/

[group('deployment')]
[doc("Watch filesystem and sync configuration to remote host on changes")]
sync-watch HOST USER=DEFAULT_USER:
  @{{ if HOST == "" { error("HOST parameter is required") } else { "" } }}
  rsync -av --filter=':- .gitignore' --exclude='.git' -e "ssh -l {{USER}}" . {{USER}}@{{HOST}}:nix-config/
  @if [ "$(uname)" = "Darwin" ]; then \
    nix run nixpkgs#fswatch -- -o --exclude='\.git' . | while read -r _; do \
      rsync -av --filter=':- .gitignore' --exclude='.git' -e "ssh -l {{USER}}" . {{USER}}@{{HOST}}:nix-config/; \
    done; \
  else \
    while true; do \
      inotifywait -r -e modify,create,delete,move --exclude '\.git' .; \
      rsync -av --filter=':- .gitignore' --exclude='.git' -e "ssh -l {{USER}}" . {{USER}}@{{HOST}}:nix-config/; \
    done; \
  fi

[group('deployment')]
[doc("Sync SSH keys to remote host")]
sync-ssh HOST USER=DEFAULT_USER:
  @{{ if HOST == "" { error("HOST parameter is required") } else { "" } }}
  rsync -av -L -e "ssh -l {{USER}}" ~/.ssh/id_ed25519* {{USER}}@{{HOST}}:~/.ssh/

[group('deployment')]
[doc("Deploy NixOS to remote host using nixos-anywhere (-u to refresh personal flake inputs first)")]
[arg("update-inputs", short="u", long="update-inputs", value="true")]
nixos-anywhere HOSTNAME IP USER="root" SSH_OPTS="" update-inputs="false":
  @{{ if HOSTNAME == "" { error("HOSTNAME parameter is required") } else { "" } }}
  @{{ if IP == "" { error("IP parameter is required") } else { "" } }}
  @{{ if update-inputs == "true" { "just rebuild-pre" } else { "true" } }}
  echo "{{IS_DARWIN}}"
  nix run github:nix-community/nixos-anywhere -- \
    {{ if IS_DARWIN == "true" { "--build-on-remote" } else { "" } }} \
    --generate-hardware-config nixos-generate-config ./hosts/nixos/{{HOSTNAME}}/hardware-configuration.nix \
    --option accept-flake-config true --debug \
    --flake .#{{HOSTNAME}} {{USER}}@{{IP}} {{SSH_OPTS}}

# Colmena deployment commands
alias d := deploy

# Leading space is load-bearing: only an IP that follows a host counts as an override.
IPV4_SUFFIX := ' [0-9]+(\.[0-9]+){3}$'

[group('deployment')]
[doc("Deploy using colmena (specify hostnames or deploys to all, use --boot to activate on next boot, -u to refresh personal flake inputs first, -r to deploy one host at a time in the given order and stop at the first failure). Follow a host with an IP to override its target address, e.g. `just deploy kvasir 10.61.30.143`; use --ip for a DNS name.")]
[arg("boot", long, value="boot")]
[arg("ip", long)]
[arg("update-inputs", short="u", long="update-inputs", value="true")]
[arg("rolling", short="r", long="rolling", value="true")]
deploy boot="switch" ip="" update-inputs="false" rolling="false" *hostnames:
  @{{ if update-inputs == "true" { "just rebuild-pre" } else { "true" } }}
  DEPLOY_TARGET_NODE="{{ replace_regex(replace_regex(hostnames, IPV4_SUFFIX, ''), '^.* ', '') }}" \
  DEPLOY_TARGET_HOST="{{ if ip != '' { ip } else if hostnames =~ IPV4_SUFFIX { replace_regex(hostnames, '^.* ', '') } else { '' } }}" \
    {{ if rolling == "true" { "just deploy-rolling " + boot + " " + replace_regex(hostnames, IPV4_SUFFIX, '') } else { COLMENA + " apply --impure " + (if hostnames != '' { '--on ' + replace(replace_regex(hostnames, IPV4_SUFFIX, ''), ' ', ',') } else { '' }) + " " + boot } }}

[private]
[script]
[doc("Build every host first, then activate them one at a time; each switch waits for its units to start, so a failure stops the rollout")]
deploy-rolling boot *hostnames:
  hosts="{{hostnames}}"
  # Captured before tr: sh has no pipefail, so a failing deploy-list would leave an empty list.
  [ -n "$hosts" ] || { all=$(just deploy-list); hosts=$(echo "$all" | tr '\n' ' '); }
  [ -n "$hosts" ] || { echo "rolling deploy: no hosts to deploy" >&2; exit 1; }
  {{COLMENA}} apply --impure --on "$(echo $hosts | tr ' ' ',')" build
  for host in $hosts; do
    echo "==> $host ({{boot}})"
    {{COLMENA}} apply --impure --on "$host" {{boot}} || { echo "rolling deploy stopped: $host failed; not started: ${hosts#*$host}" >&2; exit 1; }
  done

[private]
[script]
[doc("Make USER a trusted Nix user on HOST until its next activation, so unsigned local builds can be copied in")]
trust-remote USER HOST:
  set -euo pipefail
  trusted=$(nix store info --json --store 'ssh-ng://{{USER}}@{{HOST}}' | jq .trusted)
  [ "$trusted" = true ] && exit 0
  echo "{{USER}} is not a trusted Nix user on {{HOST}}; trusting it until the next activation (sudo needed)"
  # activation re-links /etc/nix/nix.conf, so this copy reverts on its own
  ssh -t '{{USER}}@{{HOST}}' "sudo sh -c 'cp --remove-destination \$(readlink -f /etc/nix/nix.conf) /etc/nix/nix.conf && echo extra-trusted-users = {{USER}} >> /etc/nix/nix.conf && systemctl restart nix-daemon'"

[group('deployment')]
[doc("Build configuration without deploying (specify hostnames or builds all)")]
deploy-build *hostnames:
  {{COLMENA}} build --impure {{ if hostnames != "" { "--on " + replace(hostnames, " ", ",") } else { "" } }}

[group('deployment')]
[doc("Upload keys (specify hostnames or uploads to all)")]
deploy-keys *hostnames:
  {{COLMENA}} upload-keys --impure {{ if hostnames != "" { "--on " + replace(hostnames, " ", ",") } else { "" } }}

[group('deployment')]
[doc("List all available colmena hosts")]
deploy-list:
  @nix eval .#colmena --apply 'x: builtins.filter (n: n != "meta") (builtins.attrNames x)' --json | jq -r '.[]'

[group('deployment')]
[doc("Execute command via colmena (specify hostnames or executes on all)")]
deploy-exec cmd="" *hostnames:
  @{{ if cmd == "" { error("cmd parameter is required") } else { "" } }}
  {{COLMENA}} exec --impure {{ if hostnames != "" { "--on " + replace(hostnames, " ", ",") } else { "" } }} -- {{cmd}}


# Minecraft modpack management (see scripts/modpack.sh)

[group('minecraft')]
[doc("Update a mod in a modpack")]
modpack-update name mod:
  scripts/modpack.sh update {{name}} {{mod}}

[group('minecraft')]
[doc("Update all mods in a modpack")]
modpack-update-all name:
  scripts/modpack.sh update-all {{name}}

[group('minecraft')]
[doc("Add a mod to a modpack")]
modpack-add name mod:
  scripts/modpack.sh add {{name}} {{mod}}

[group('minecraft')]
[doc("Remove a mod from a modpack")]
modpack-remove name mod:
  scripts/modpack.sh remove {{name}} {{mod}}

[group('minecraft')]
[doc("List all modpacks")]
modpack-list:
  @scripts/modpack.sh list

[group('minecraft')]
[doc("Start packwiz dev server for rapid modpack iteration")]
modpack-serve name:
  scripts/modpack.sh serve {{name}}

[group('minecraft')]
[doc("Refresh packwiz index for a modpack")]
modpack-refresh name:
  scripts/modpack.sh refresh {{name}}

[group('minecraft')]
[doc("Check mod compatibility for a Minecraft version")]
modpack-compat modpack mc_version:
  scripts/modpack.sh compat {{modpack}} {{mc_version}}

[group('minecraft')]
[doc("Find the newest Minecraft version every mod in a modpack supports")]
modpack-upgrade-target name:
  scripts/modpack.sh upgrade-target {{name}}

[group('validation')]
[doc("Check package compatibility of a host against a target platform")]
check-platform-compat hostname target="aarch64-linux":
  scripts/check-platform-compat.sh {{hostname}} {{target}}

# Below is random commands incase I forget

[group('utilities')]
[doc("Manually create systemd temporary files")]
tmpfiles-create:
  sudo systemd-tmpfiles --create

[script]
[group('utilities')]
[doc("Show firewall-allowed TCP/UDP ports with the .nix file that opened each (requires sudo)")]
firewall-ports:
  set -euo pipefail
  config_dir="{{justfile_directory()}}"

  this_host=$(hostname)
  exclude_args=()
  for d in "$config_dir"/hosts/nixos/*/ "$config_dir"/hosts/darwin/*/; do
    [ -d "$d" ] || continue
    name=$(basename "$d")
    [ "$name" != "$this_host" ] && exclude_args+=("--exclude-dir=$name")
  done

  lookup() {
    local port="$1"
    local needle="${port%%-*}"
    local match
    match=$(grep -rlE "allowed(TCP|UDP)(Ports|PortRanges)" "$config_dir" --include='*.nix' "${exclude_args[@]}" 2>/dev/null \
      | xargs grep -lE "\\b${needle}\\b" 2>/dev/null | head -n1)
    if [ -n "$match" ]; then
      echo "${match#$config_dir/}"
    else
      echo "(NixOS upstream module)"
    fi
  }

  extract() {
    sudo "$1" -S nixos-fw | awk -v proto="$2" '
      $0 ~ "-p "proto" .* --dport" {
        for (i=1; i<=NF; i++) if ($i == "--dport") { print $(i+1); break }
      }
    ' | sed 's/:/-/'
  }

  printf "%-4s %-12s %s\n" PROTO PORT SOURCE
  for proto in tcp udp; do
    while read -r port; do
      [ -z "$port" ] && continue
      printf "%-4s %-12s %s\n" "${proto^^}" "$port" "$(lookup "$port")"
    done < <(extract iptables "$proto")
  done

[group('utilities')]
[doc("Browse disk usage as a treemap in a window (your files only)")]
disk-usage-gui:
  nix run nixpkgs#kdePackages.filelight

[group('utilities')]
[doc("Find what's eating disk space, including system files (requires sudo)")]
disk-usage path="/":
  # absolute path because gdu lives in ~/.nix-profile/bin, outside root's PATH
  sudo "$(command -v gdu)" --no-cross {{path}}

[group('utilities')]
[doc("Flush DNS resolver cache")]
flush-dns:
  resolvectl flush-caches

[group('utilities')]
[doc("Unblock WiFi radio (fixes rfkill soft-block after suspend/resume)")]
wifi-unblock:
  rfkill unblock wifi
  sudo systemctl restart NetworkManager

[script]
[group('utilities')]
[doc("Full audio stack restart (PipeWire + WirePlumber + pipewire-pulse), then restart Noctalia")]
restart-audio:
  set -euo pipefail
  echo "Restarting audio stack..."
  systemctl --user restart wireplumber.service pipewire-pulse.service pipewire.service
  sleep 1
  if systemctl --user list-unit-files pipewire-link-main-input.service &>/dev/null; then
    echo "Restarting pipewire-link-main-input..."
    systemctl --user restart pipewire-link-main-input.service
  fi
  echo "Restarting Noctalia..."
  just restart-noctalia

[script]
[group('utilities')]
[doc("Restart Noctalia (Hyprland bar)")]
restart-noctalia:
  set -euo pipefail
  systemctl --user restart noctalia.service
  echo "Restarted noctalia.service"

[script]
[group('utilities')]
[doc("Restart Plasma shell (KDE Plasma desktop)")]
restart-plasma:
  if pgrep plasmashell > /dev/null; then \
    echo "Restarting Plasma shell..."; \
    pkill plasmashell && sleep 2 && plasmashell > /dev/null 2>&1 & \
    echo "Plasma shell restarted"; \
  else \
    echo "Plasma shell is not running, starting it..."; \
    plasmashell > /dev/null 2>&1 & \
    echo "Plasma shell started"; \
  fie

# K3s cluster management commands

# Helper to run command locally or via SSH based on hostname
[script]
[private]
_run-on HOST USER CMD:
  if [ "{{HOST}}" = "$(hostname)" ] || [ "{{HOST}}" = "$(hostname -s)" ]; then
    eval "{{CMD}}"
  else
    ssh -t -l {{USER}} {{HOST}} '{{CMD}}'
  fi

[group('k3s')]
[doc("Reset k3s on specified node (removes all k3s data)")]
k3s-reset HOST USER=DEFAULT_USER WAIT="true":
  @{{ if HOST == "" { error("HOST parameter is required") } else { "" } }}
  @echo "WARNING: This will completely reset k3s on {{HOST}}, removing all cluster data!"
  @if [ "{{WAIT}}" = "true" ]; then echo "Press Ctrl+C to cancel, or wait 5 seconds to continue..."; sleep 5; fi
  just _run-on {{HOST}} {{USER}} 'sudo systemctl stop k3s || true; sudo systemctl stop k3s-agent || true; sudo rm -rf /var/lib/rancher /etc/rancher; sudo ip addr flush dev lo; sudo ip addr add 127.0.0.1/8 dev lo'
  @echo "k3s reset complete on {{HOST}}"

[group('k3s')]
[doc("Reset entire asgard cluster (odin, loki, thor)")]
k3s-reset-asgard USER=DEFAULT_USER:
  @echo "WARNING: This will completely reset the entire asgard cluster!"
  @echo "Press Ctrl+C to cancel, or wait 5 seconds to continue..."
  @sleep 5
  just k3s-reset odin {{USER}} false
  just k3s-reset loki {{USER}} false
  just k3s-reset thor {{USER}} false
  @echo "Asgard cluster reset complete"

[group('k3s')]
[doc("Get k3s cluster node status")]
k3s-status HOST USER=DEFAULT_USER:
  @{{ if HOST == "" { error("HOST parameter is required") } else { "" } }}
  just _run-on {{HOST}} {{USER}} 'sudo kubectl get nodes -o wide; echo "---"; sudo kubectl get pods -A'

[group('k3s')]
[doc("View k3s service logs on specified node")]
k3s-logs HOST USER=DEFAULT_USER:
  @{{ if HOST == "" { error("HOST parameter is required") } else { "" } }}
  just _run-on {{HOST}} {{USER}} 'sudo journalctl -u k3s -u k3s-agent -f'

[script]
[group('setup')]
[doc("Sync .git/hooks/ in existing clones to match the template dir — adds new hooks, prunes symlinks for hooks removed from the template. New clones get hooks via init.templateDir.")]
setup-git-hooks *roots="$HOME/Projects/code $HOME/home":
  set -euo pipefail
  template="$HOME/.config/git/template/hooks"
  if [ ! -d "$template" ]; then
    echo "no template dir at $template — run 'just rebuild' first" >&2
    exit 1
  fi
  count=0
  pruned=0
  for root in {{roots}}; do
    [ -d "$root" ] || continue
    while IFS= read -r -d '' gitdir; do
      for hook in "$template"/*; do
        [ -e "$hook" ] || continue
        ln -sf "$hook" "$gitdir/hooks/$(basename "$hook")"
      done
      # Drop symlinks pointing into our template dir whose target is gone.
      while IFS= read -r -d '' link; do
        case "$(readlink "$link")" in
          "$template"/*)
            if [ ! -e "$link" ]; then
              rm "$link"
              pruned=$((pruned + 1))
            fi
            ;;
        esac
      done < <(find "$gitdir/hooks" -maxdepth 1 -type l -print0)
      count=$((count + 1))
    done < <(find "$root" -type d -name .git -prune -print0)
  done
  echo "synced $(ls "$template" 2>/dev/null | wc -l) hook(s) across $count repo(s), pruned $pruned dead link(s)"

[group('setup')]
[doc("Configure rclone remote (interactive OAuth flow)")]
setup-rclone:
  @echo "Setting up rclone remote..."
  @echo "When prompted:"
  @echo "  1. Press 'n' for new remote"
  @echo "  2. Name it (e.g., AddG, Work, Dropbox)"
  @echo "  3. Choose remote type (drive, dropbox, onedrive, etc.)"
  @echo "  4. Follow the prompts and complete OAuth in browser"
  @echo ""
  nix run nixpkgs#rclone -- config --config ~/.config/rclone/mounts.conf
  @echo ""
  @echo "Done! Add the remote to rclone.nix and run 'just rebuild'"
  @echo "Your drive will mount at ~/cloud/<remote-name>"
