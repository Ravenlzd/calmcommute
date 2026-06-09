#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
port="${PORT:-8080}"

if ! command -v node >/dev/null 2>&1; then
  printf 'Node.js is not installed or not in PATH.\n' >&2
  exit 69
fi

if ! command -v dns-sd >/dev/null 2>&1; then
  printf 'dns-sd is required for iPhone auto-discovery on macOS.\n' >&2
  exit 69
fi

cd "$project_root"

printf 'CalmCommute backend is running on http://localhost:%s\n' "$port"
printf 'Automatic iPhone discovery is advertising _calmcommute._tcp on this Mac.\n'
printf 'Keep this terminal open while testing. Press Ctrl+C to stop the backend.\n'

PORT="$port" node Backend/server.js
