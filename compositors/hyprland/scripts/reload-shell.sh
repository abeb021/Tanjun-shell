#!/usr/bin/env bash
# Super+Shift+R: reload Hyprland, then restart Quickshell.
# Host is ~/.config/quickshell (install plants that link). No clone path.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
wait_py="$here/../../../shell/scripts/tanjun-wait-qs.py"
state="${XDG_STATE_HOME:-$HOME/.local/state}/tanjun"
mkdir -p "$state"
log="$state/reload.log"

# Quickshell is `quickshell` on distro packages, but NixOS wraps the binary as
# `.quickshell-wrapped`; the kernel truncates comm to 15 characters
# (`.quickshell-wra`). Match the process name, never a PID file.
qs_pids() {
  local dir pid comm stat state
  for dir in /proc/[0-9]*; do
    pid="${dir#/proc/}"
    [[ "$pid" == "$$" ]] && continue
    comm=""
    { IFS= read -r comm < "$dir/comm"; } 2>/dev/null || continue
    case "$comm" in
      quickshell|quickshell-wra*|.quickshell-wrapped|.quickshell-wra*) ;;
      *) continue ;;
    esac
    state=""
    if { IFS= read -r stat < "$dir/stat"; } 2>/dev/null; then
      stat="${stat##*) }"
      state="${stat%% *}"
    fi
    case "$state" in Z|X) continue ;; esac
    printf '%s\n' "$pid"
  done
}

stop_shell() {
  local -a pids=()
  local i
  mapfile -t pids < <(qs_pids | sort -u)
  [[ ${#pids[@]} -eq 0 ]] && return 0
  kill "${pids[@]}" 2>/dev/null || true
  for i in $(seq 1 30); do
    sleep 0.1
    mapfile -t pids < <(qs_pids | sort -u)
    [[ ${#pids[@]} -eq 0 ]] && return 0
    if [[ "$i" -eq 15 ]]; then
      kill -9 "${pids[@]}" 2>/dev/null || true
    fi
  done
  mapfile -t pids < <(qs_pids | sort -u)
  [[ ${#pids[@]} -gt 0 ]] && return 1
  return 0
}

# Stop the old shell before truncating the log so its shutdown output cannot
# race the readiness check for the new process. If it survives SIGTERM and
# SIGKILL, abort instead of launching a duplicate.
if ! stop_shell; then
  {
    echo "=== $(date -Iseconds) ==="
    echo "old quickshell failed to exit; refusing to launch a duplicate"
  } >>"$log" 2>&1
  exit 1
fi

{
  echo "=== $(date -Iseconds) ==="
  hyprctl reload >/dev/null 2>&1 || true
  if ! command -v quickshell >/dev/null; then
    echo "quickshell not on PATH"
    exit 1
  fi
} >"$log" 2>&1
nohup quickshell --no-duplicate --no-color >>"$log" 2>&1 &
pid=$!
if ! python3 "$wait_py" "$log" "$pid"; then
  echo "quickshell failed to load; see $log" >>"$log"
  kill "$pid" 2>/dev/null || true
  exit 1
fi
disown "$pid" 2>/dev/null || true
exit 0
