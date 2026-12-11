#!/usr/bin/env bash
# scripts/start-conky.sh
# Launch all gtex62-clean-suite-e Conky instances (chassis + standalones).
# Prefers the core launcher when available; falls back to direct conky invocations.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUITE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

RUNTIME_ROOT="${GTEX62_CONFIG_DIR:-${GTEX62_CONKY_CONFIG_DIR:-$HOME/.config/gtex62-core}}"
CACHE_ROOT="${GTEX62_CACHE_DIR:-${GTEX62_CONKY_CACHE_DIR:-$HOME/.cache/gtex62-core}}"
CORE_REPO="${GTEX62_CORE_DIR:-${GTEX62_CONKY_ENGINE_DIR:-$HOME/.config/conky/gtex62-core}}"
CORE_LAUNCHER="${GTEX62_CORE_LAUNCHER:-${GTEX62_CONKY_LAUNCHER:-$CORE_REPO/bin/gtex62-core-launch}}"
SHARED_ASSETS_ROOT="${GTEX62_SHARED_ASSETS:-${GTEX62_CONKY_SHARED_ASSETS:-$HOME/.config/conky/gtex62-shared-assets}}"
WALLPAPER_DIR="${GTEX62_WALLPAPERS_DIR:-${GTEX62_CONKY_WALLPAPERS_DIR:-$SHARED_ASSETS_ROOT/wallpapers}}"

# Export vars that Conky conf preambles and Lua view models need
export CONKY_SUITE_DIR="$SUITE_DIR"
export GTEX62_SUITE_ID="clean-e"
export GTEX62_CONFIG_DIR="$RUNTIME_ROOT"
export GTEX62_CACHE_DIR="$CACHE_ROOT"
export GTEX62_CONKY_SUITE_ID="clean-e"
export GTEX62_CONKY_CONFIG_DIR="$RUNTIME_ROOT"
export GTEX62_CONKY_CACHE_DIR="$CACHE_ROOT"
export GTEX62_SHARED_ASSETS="$SHARED_ASSETS_ROOT"
export GTEX62_SHARED_ASSETS_DIR="$SHARED_ASSETS_ROOT"
export GTEX62_WALLPAPERS_DIR="$WALLPAPER_DIR"
export GTEX62_CONKY_SHARED_ASSETS="$SHARED_ASSETS_ROOT"
export GTEX62_CONKY_WALLPAPERS_DIR="$WALLPAPER_DIR"

# -- Baseline toolchain (jq, python3) --------------------------------------
missing_tools=()
for tool in jq python3; do
  command -v "$tool" >/dev/null 2>&1 || missing_tools+=("$tool")
done
if (( ${#missing_tools[@]} > 0 )); then
  echo "Missing required tool(s): ${missing_tools[*]}" >&2
  echo "Most gtex62 data providers depend on jq and python3; without them the meters freeze silently." >&2
  echo "Install them (see Requirements in $SUITE_DIR/README.md), then run this again." >&2
  exit 1
fi

# -- Bootstrap runtime if needed ------------------------------------------
if [[ ! -f "$RUNTIME_ROOT/suites/clean-e.toml" ]]; then
  "$SUITE_DIR/scripts/bootstrap-runtime.sh"
fi

# -- Palette handoff from the launcher -------------------------------------
# Maps GTEX62_CONKY_PALETTE_OVERRIDE onto this suite's own GTEX62_PALETTE. This
# suite never prompts; the wallpaper handoff is handled further down.
if [[ -n "${GTEX62_CONKY_PALETTE_OVERRIDE:-}" ]]; then
  if awk -v want="$GTEX62_CONKY_PALETTE_OVERRIDE" '
       /^palettes\["/ { n = $0; sub(/^palettes\["/, "", n); sub(/"\].*/, "", n); if (n == want) found = 1 }
       END { exit !found }
     ' "$SUITE_DIR/theme/clean-palettes.lua" 2>/dev/null; then
    export GTEX62_PALETTE="$GTEX62_CONKY_PALETTE_OVERRIDE"
    echo "clean-suite-e palette: $GTEX62_PALETTE (from combo selection)"
  else
    echo "Warning: palette '$GTEX62_CONKY_PALETTE_OVERRIDE' not found for clean-suite-e; ignoring the override." >&2
  fi
fi

# -- Stop any running instances -------------------------------------------
PIDS_DIR="$CACHE_ROOT/runtime/pids"
mkdir -p "$PIDS_DIR"

stop_pid_file() {
  local file="$1"
  local pid=""
  [[ -f "$file" ]] || return 0
  pid="$(cat "$file" 2>/dev/null || true)"
  if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
    kill "$pid" 2>/dev/null || true
  fi
}

wait_pid_exit() {
  local file="$1"
  local pid=""
  [[ -f "$file" ]] || return 0
  pid="$(cat "$file" 2>/dev/null || true)"
  [[ -n "$pid" ]] || return 0
  local _i
  for _i in {1..30}; do
    kill -0 "$pid" 2>/dev/null || return 0
    sleep 0.1
  done
}

for chassis in monitor ambient media notes calendar pfsense; do
  stop_pid_file "$PIDS_DIR/clean-e-${chassis}.pid"
done
pkill -f "clean-(monitor|ambient|media|notes|calendar|pfsense).conky.conf" 2>/dev/null || true
for chassis in monitor ambient media notes calendar pfsense; do
  wait_pid_exit "$PIDS_DIR/clean-e-${chassis}.pid"
done

is_companion() {
  local manifest="$1/suite.toml"
  [[ -f "$manifest" ]] || return 1
  awk '
    /^\[/ { in_launch = ($0 ~ /^\[launch\][[:space:]]*(#.*)?$/); next }
    in_launch && /^[[:space:]]*companion[[:space:]]*=[[:space:]]*true[[:space:]]*(#.*)?$/ { found = 1 }
    END { exit !found }
  ' "$manifest"
}

# -- Enforce suite exclusivity ---------------------------------------------
# Only one main suite may run at a time. Companions — suites whose suite.toml
# declares `[launch] companion = true`, e.g. SitRep and Doctor — may run
# alongside any main suite, so they're skipped here; a sibling with no
# manifest or no such key is stopped. Match on each other suite's widgets/
# path — the same scoped convention this script and gtex62-osa already use
# for their own self-stop — rather than a blanket `pkill -x conky`, so
# companions are never touched. Killing a suite's conky window is enough to
# bring the whole suite down: a core-launcher-managed suite (osa) blocks on
# `wait "$CONKY_PID"` and exits once it's gone, and its refresh loops
# self-terminate on their next `kill -0 "$CONKY_PID"` check.
CONKY_ROOT="$(dirname "$SUITE_DIR")"
for other_dir in "$CONKY_ROOT"/*/; do
  other_dir="${other_dir%/}"
  [[ "$other_dir" == "$SUITE_DIR" ]] && continue
  is_companion "$other_dir" && continue
  [[ -d "$other_dir/widgets" ]] || continue
  pkill -f "$other_dir/widgets/" 2>/dev/null || true
done

# -- Wallpaper handoff from the launcher -----------------------------------
# Applies GTEX62_CONKY_WALLPAPER_OVERRIDE (a file name in the shared wallpaper
# directory, or "none") with feh, as the other suites do. This suite never
# prompts, so with no override the desktop is left as it is.
apply_wallpaper_override() {
  local override="${GTEX62_CONKY_WALLPAPER_OVERRIDE:-}"
  local cache_dir="$CACHE_ROOT/runtime"
  [[ -n "$override" ]] || return 0
  mkdir -p "$cache_dir"

  if [[ "$override" == "none" ]]; then
    echo "none" > "$cache_dir/clean-e-wallpaper"
    echo "clean-suite-e wallpaper: none (from combo selection)"
    return 0
  fi

  if [[ ! -f "$WALLPAPER_DIR/$override" ]]; then
    echo "Warning: wallpaper '$override' not found in $WALLPAPER_DIR; leaving the wallpaper as it is." >&2
    return 0
  fi

  echo "$override" > "$cache_dir/clean-e-wallpaper"
  echo "clean-suite-e wallpaper: $override (from combo selection)"
  if command -v feh >/dev/null 2>&1; then
    feh --no-xinerama --bg-fill "$WALLPAPER_DIR/$override" || echo "feh failed; continuing without changing wallpaper."
  else
    echo "feh not found; skipping wallpaper apply."
  fi
}

apply_wallpaper_override

# -- Prefer core launcher -------------------------------------------------
if [[ -x "$CORE_LAUNCHER" ]]; then
  if command -v setsid >/dev/null 2>&1; then
    setsid -f "$CORE_LAUNCHER" --suite clean-e >/dev/null 2>&1
  else
    nohup "$CORE_LAUNCHER" --suite clean-e >/dev/null 2>&1 &
    disown || true
  fi
  exit 0
fi

# -- Fallback: launch four Conky processes directly -----------------------
echo "Core launcher not found at: $CORE_LAUNCHER"
echo "Launching Conky chassis directly."

launch_chassis() {
  local id="$1"
  local conf="$2"
  local pid_file="$PIDS_DIR/clean-e-${id}.pid"

  nohup conky -c "$conf" >/dev/null 2>&1 &
  local pid=$!
  printf '%s\n' "$pid" > "$pid_file"
  disown "$pid" || true
  echo "  [${id}] pid=${pid}"
}

launch_chassis "monitor"  "$SUITE_DIR/widgets/clean-monitor.conky.conf"
launch_chassis "ambient"  "$SUITE_DIR/widgets/clean-ambient.conky.conf"
launch_chassis "media"    "$SUITE_DIR/widgets/clean-media.conky.conf"
launch_chassis "notes"    "$SUITE_DIR/widgets/clean-notes.conky.conf"
launch_chassis "calendar" "$SUITE_DIR/widgets/clean-calendar.conky.conf"
launch_chassis "pfsense"  "$SUITE_DIR/widgets/clean-pfsense.conky.conf"

echo "All chassis launched."
