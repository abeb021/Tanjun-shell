#!/usr/bin/env bash
set -euo pipefail
# Decode one cliphist row into ~/.cache/tanjun/clip/<id> and print the path.
# `--gc` trims the cache once; decode does not walk the directory.
dir="${XDG_CACHE_HOME:-$HOME/.cache}/tanjun/clip"
mkdir -p "$dir"

if [[ "${1:-}" == "--gc" ]]; then
  find "$dir" -type f -mtime +3 -delete 2>/dev/null || true
  while [[ "$(du -sk "$dir" 2>/dev/null | cut -f1)" -gt 32768 ]]; do
    oldest="$(find "$dir" -type f -printf '%T@ %p\n' 2>/dev/null | sort -n | head -1 | cut -d' ' -f2-)"
    [[ -n "$oldest" ]] || break
    rm -f "$oldest"
  done
  exit 0
fi

# The row id arrives on stdin so clipboard content never appears in argv.
# Keep a single-argument fallback for older callers, but only the numeric id
# prefix is ever used.
if [[ $# -ge 1 && -n "${1:-}" ]]; then
  raw="$1"
else
  IFS= read -r raw || true
fi
[[ -n "${raw:-}" ]] || exit 1
id="${raw%%$'\t'*}"
id="${id//[^0-9]/}"
[[ -n "$id" ]] || exit 1
out="$dir/$id"
if [[ ! -s "$out" ]]; then
  tmp="$(mktemp "$dir/.$id.XXXXXX")" || exit 1
  if cliphist decode "$id" >"$tmp" 2>/dev/null && [[ -s "$tmp" ]]; then
    mv -f "$tmp" "$out"
  else
    rm -f "$tmp"
    exit 1
  fi
fi
printf '%s\n' "$out"
