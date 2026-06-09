#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf 'Usage: %s nice|spy [remote-directory]\n' "$0"
  printf 'Example: %s nice ~/calmcommute\n' "$0"
}

if [[ $# -lt 1 || $# -gt 2 ]]; then
  usage
  exit 64
fi

case "$1" in
  nice)
    host="2026ss-IMS25-SecureIOSDevel-T04-nice-Student"
    ;;
  spy)
    host="2026ss-IMS25-SecureIOSDevel-T04-spy-Student"
    ;;
  *)
    usage
    exit 64
    ;;
esac

remote_dir="${2:-~/calmcommute}"
project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

rsync -az --delete \
  --exclude '.git/' \
  --exclude '.DS_Store' \
  --exclude 'DerivedData/' \
  --exclude '.build/' \
  --exclude 'xcuserdata/' \
  --exclude '*.xcuserstate' \
  --exclude 'Backend/uploads.json' \
  "$project_root/" "$host:$remote_dir/"

printf 'Deployed CalmCommute to %s:%s\n' "$host" "$remote_dir"
