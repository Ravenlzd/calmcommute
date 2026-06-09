#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
port="${PORT:-8080}"
pid_file="$project_root/.calmcommute-backend.pid"
log_file="${TMPDIR:-/tmp}/calmcommute-backend.log"

if ! command -v node >/dev/null 2>&1; then
  printf 'Node.js is not installed or not in PATH.\n' >&2
  exit 69
fi

if ! command -v dns-sd >/dev/null 2>&1; then
  printf 'dns-sd is required for iPhone auto-discovery on macOS.\n' >&2
  exit 69
fi

cd "$project_root"

if [[ -f "$pid_file" ]]; then
  old_pid="$(cat "$pid_file")"
  if [[ -n "$old_pid" ]] && kill -0 "$old_pid" 2>/dev/null; then
    kill "$old_pid" 2>/dev/null || true
  fi
fi

nohup env PORT="$port" node Backend/server.js >"$log_file" 2>&1 &
printf '%s\n' "$!" > "$pid_file"

printf 'CalmCommute backend is running at http://localhost:%s\n' "$port"
printf 'Automatic iPhone discovery is advertising _calmcommute._tcp on this Mac.\n'
printf 'Backend log: %s\n' "$log_file"
