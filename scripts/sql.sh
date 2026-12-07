#!/usr/bin/env bash
# Opens an interactive SQL*Plus session as one of the lab users.
set -euo pipefail

source "$(dirname "$0")/lib.sh"

if [[ $# -ne 1 ]]; then
  echo "usage: bash scripts/sql.sh dba|manager|user1|user2" >&2
  exit 2
fi

compose exec -it "$SERVICE" sqlplus "$(conn_string "$1")"
