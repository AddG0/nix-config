#!/usr/bin/env bash
set -eou pipefail
# shellcheck disable=SC2086

# Source helpers
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

# Usage: $0 [-h] [-t] [-v] [-m mode] [-r target] [host] [-- nix args...]
#  -h             Display this help message.
#  -t             Enable trace mode (adds --show-trace flag).
#  -v             Enable verbose/debug output.
#  -m mode        Rebuild mode: switch (default), boot, test, or build.
#  -r target      Activate on this ssh host (user@host) instead of locally; still builds here.
#                 Asks first when host names a config other than the target's hostname.
#  host           Host name; defaults to the target's hostname with -r, else this machine's.
#  nix args...    Any positional args after the host are forwarded verbatim to
#                 nixos-rebuild/nh (e.g. --option substitute false, --fast).
#  NOM=true       Show nh's nom build tree; off by default, its log parsing throttles chatty builds.

usage() {
  echo "Usage: $0 [-h] [-t] [-v] [-m mode] [-r target] [host] [-- nix args...]"
  exit 1
}

# Check if a command exists
command_exists() {
  command -v "$1" &>/dev/null
}

# Default configuration values
TRACE="false"
MODE="switch"
TARGET=""

# Parse options
while getopts "hvtm:r:" opt; do
  case "$opt" in
  h) usage ;;
  v) DEBUG_MODE=true ;;
  t) TRACE="true" ;;
  m) MODE="$OPTARG" ;;
  r) TARGET="$OPTARG" ;;
  *) usage ;;
  esac
done
shift $((OPTIND - 1))

# Validate mode
if [[ $MODE != "switch" && $MODE != "boot" && $MODE != "test" && $MODE != "build" ]]; then
  log_error "Invalid mode: $MODE (must be 'switch', 'boot', 'test', or 'build')"
  exit 1
fi

# Args after the host forward verbatim to the underlying nix command.
HOST="${1:-}"
shift || true
EXTRA_NIX_ARGS=("$@")

if [ -n "${TARGET}" ]; then
  remote_host=$(ssh -n "${TARGET}" hostname) || {
    log_error "Could not read the hostname of ${TARGET}"
    exit 1
  }
  if [ -z "${HOST}" ]; then
    HOST="${remote_host}"
  elif [ "${HOST}" != "${remote_host}" ]; then
    no_or_yes "${TARGET} is ${remote_host}, not ${HOST}. Activate ${HOST} on it anyway?" || exit 1
  fi
  just trust-remote "${TARGET%%@*}" "${TARGET#*@}"
fi
HOST="${HOST:-$(hostname)}"

# Build switch arguments for nix commands
# --fallback so a flaky binary cache doesn't kill the rebuild
TRACE_FLAG="--fallback"
switch_args="--fallback "
if [ "${TRACE}" = "true" ]; then
  TRACE_FLAG+=" --show-trace"
  switch_args+="--show-trace "
fi
switch_args+="--flake .#${HOST} ${MODE}"

SUDO="sudo"
[ "${MODE}" = "build" ] && SUDO=""

# OS-specific rebuild function for Darwin
rebuild_darwin() {
  log_info "Starting Darwin rebuild"
  mkdir -p "${HOME}/.config/nix"
  local CONF="${HOME}/.config/nix/nix.conf"
  if [ ! -f "${CONF}" ]; then
    cat <<-EOF >"${CONF}"
			            experimental-features = nix-command flakes
		EOF
  fi

  # Ensure git is installed for tagging/version control
  if ! command_exists git; then
    log_info "Installing Xcode tools..."
    xcode-select --install || {
      log_error "xcode-select installation failed"
      return 1
    }
  fi

  log_info "====== REBUILD ======"
  if command_exists nh && [ "${USE_NH:-true}" = "true" ]; then
    if [ "${MODE}" != "switch" ] && [ "${MODE}" != "build" ]; then
      log_error "nh darwin only supports switch and build, not '${MODE}'; rerun with use-nh=false"
      return 1
    fi
    log_debug "Using nh darwin command for rebuild (host: ${HOST})"
    local nom_args=(--no-nom)
    [ "${NOM:-false}" = "true" ] && nom_args=()
    nh darwin ${MODE} . --hostname "${HOST}" ${nom_args[@]+"${nom_args[@]}"} -- $TRACE_FLAG ${EXTRA_NIX_ARGS[@]+"${EXTRA_NIX_ARGS[@]}"}
  elif command_exists darwin-rebuild; then
    log_debug "Using darwin-rebuild with arguments: ${switch_args}"
    # Activation needs sudo; a plain build must not, or ./result ends up root-owned.
    $SUDO darwin-rebuild ${switch_args} ${EXTRA_NIX_ARGS[@]+"${EXTRA_NIX_ARGS[@]}"}
  else
    log_debug "darwin-rebuild not found; using 'nix run nix-darwin'"
    # Back up stock macOS shell files so first activation won't refuse to clobber them.
    for f in /etc/bashrc /etc/zshrc /etc/zprofile /etc/zshenv /etc/bash.bashrc; do
      if [ -e "$f" ] && [ ! -e "$f.before-nix-darwin" ]; then
        log_debug "Backing up $f -> $f.before-nix-darwin"
        sudo mv "$f" "$f.before-nix-darwin"
      fi
    done
    # Bootstrap-only: this is the one path that runs under the fresh installer
    # daemon (flakes off, max-jobs=1) before our nix.settings is applied.
    # Use NIX_CONFIG (not CLI flags) so the settings propagate into the nested
    # `nix build` that darwin-rebuild spawns for the actual system closure.
    sudo env NIX_CONFIG="experimental-features = nix-command flakes
max-jobs = auto" nix run nix-darwin -- ${switch_args} ${EXTRA_NIX_ARGS[@]+"${EXTRA_NIX_ARGS[@]}"}
  fi
}

# OS-specific rebuild function for Linux (or non‑Darwin)
rebuild_linux() {
  log_info "Starting Linux rebuild"
  log_info "====== REBUILD ======"
  local notify_dir
  notify_dir="$(realpath "$(dirname "${BASH_SOURCE[0]}")")/sudo-notify"
  export SUDO_NOTIFY_HOST="${HOST}"
  if [ "${NOM:-false}" = "true" ] && command_exists nh && [ "${USE_NH:-true}" = "true" ]; then
    log_debug "Using nh with nom for rebuild (host: ${HOST}, target: ${TARGET:-local})"
    # sudo-notify is a local path, so a remote target keeps nh's own sudo prompt.
    local nh_args=(-e "${notify_dir}/sudo")
    [ -n "${TARGET}" ] && nh_args=(--target-host "${TARGET}")
    nh os ${MODE} . --hostname "${HOST}" "${nh_args[@]}" -- $TRACE_FLAG ${EXTRA_NIX_ARGS[@]+"${EXTRA_NIX_ARGS[@]}"}
    return
  fi

  # --fast only stops nixos-rebuild re-executing itself, which --store-path never does.
  local nix_args=() arg
  for arg in ${EXTRA_NIX_ARGS[@]+"${EXTRA_NIX_ARGS[@]}"}; do
    [ "$arg" = "--fast" ] || nix_args+=("$arg")
  done

  local built=$SECONDS out
  out=$(nix build --no-link --print-out-paths ".#nixosConfigurations.${HOST}.config.system.build.toplevel" $TRACE_FLAG ${nix_args[@]+"${nix_args[@]}"})
  log_info "Built in $(format_duration $((SECONDS - built)))"
  if [ "${MODE}" = "build" ]; then
    log_info "Built ${out}"
    return
  fi

  if [ -n "${TARGET}" ]; then
    # Copied up front so dix can diff on the target, where its current system lives.
    # Unsigned local builds; the target's trusted-users gates this, as with nh's own copy.
    nix copy --no-check-sigs --to "ssh-ng://${TARGET}" "${out}"
    if ! ssh "${TARGET}" nix run nixpkgs#dix -- diff /run/current-system "${out}"; then
      log_warning "Could not diff ${TARGET}'s /run/current-system against ${out}; activating anyway"
    fi
    nixos-rebuild "${MODE}" --store-path "${out}" --target-host "${TARGET}" --elevate sudo --ask-elevate-password
    return
  fi

  if ! nix run nixpkgs#dix -- diff /run/current-system "${out}"; then
    log_warning "Could not diff /run/current-system against ${out}; activating anyway"
  fi
  # nixos-rebuild elevates with the first sudo on PATH; sudo-notify pings the desktop while its prompt waits.
  PATH="${notify_dir}:${PATH}" nixos-rebuild "${MODE}" --store-path "${out}" --elevate sudo
}

# Execute the rebuild command
REBUILD_START=$SECONDS
if [ "$(uname -s)" == "Darwin" ]; then
  rebuild_darwin
else
  rebuild_linux
fi

is_git_repo && log_info "====== POST‑REBUILD ======"
log_info "Rebuilt successfully in $(format_duration $((SECONDS - REBUILD_START)))"

# Check for pending git changes before tagging the commit as buildable.
if is_git_repo && git diff --exit-code >/dev/null && git diff --staged --exit-code >/dev/null; then
  if git tag --points-at HEAD | grep -q buildable; then
    log_warning "Current commit is already tagged as buildable"
  else
    # Signed (git.nix), so a keyless host goes untagged instead of failing the rebuild.
    if git tag buildable-"$(date +%Y%m%d%H%M%S)" -m '' 2>/dev/null; then
      log_info "Tagged current commit as buildable"
    fi
  fi
else
  log_warning "There are pending changes that could affect the build. Commit them before tagging."
fi
