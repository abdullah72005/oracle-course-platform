#!/usr/bin/env bash
# Shared helpers for the project pipeline.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_FILE="$ROOT_DIR/docker-compose.yml"
OUTPUT_DIR="$ROOT_DIR/output"
SERVICE=oracle
SQL_MOUNT=/opt/project

# Local lab credentials. They are not secrets, and they are repeated only in
# the CREATE USER / IDENTIFIED BY statements.
SYS_PASSWORD="${ORACLE_PASSWORD:-CourseLab2024}"
MANAGER_PASSWORD="ManagerLab2024"
USER1_PASSWORD="User1Lab2024"
USER2_PASSWORD="User2Lab2024"

TNS_ALIAS="//localhost:1521/FREEPDB1"

compose() {
  docker compose -f "$COMPOSE_FILE" "$@"
}

conn_string() {
  case "$1" in
    dba)     echo "sys/${SYS_PASSWORD}@${TNS_ALIAS} as sysdba" ;;
    manager) echo "manager_user/${MANAGER_PASSWORD}@${TNS_ALIAS}" ;;
    user1)   echo "user1/${USER1_PASSWORD}@${TNS_ALIAS}" ;;
    user2)   echo "user2/${USER2_PASSWORD}@${TNS_ALIAS}" ;;
    *)
      echo "unknown user: $1" >&2
      return 2
      ;;
  esac
}

db_ready() {
  compose exec -T "$SERVICE" sqlplus -S -L "$(conn_string dba)" <<'SQL' >/dev/null 2>&1
WHENEVER SQLERROR EXIT FAILURE
SELECT 1 FROM dual;
EXIT
SQL
}

db_wait() {
  local tries=0
  until db_ready; do
    tries=$((tries + 1))
    if (( tries > 120 )); then
      echo "Database did not accept connections after $((tries * 2))s" >&2
      return 1
    fi
    sleep 2
  done
}

# run_sql <user> <script> <log name> [--allow-errors]
# The script path is relative to the repository root and is mounted at
# /opt/project inside the container. Output is captured on the host.
run_sql() {
  local who=$1 script=$2 logname=$3
  local allow_errors=0
  if [[ ${4:-} == "--allow-errors" ]]; then
    allow_errors=1
  fi

  local log="$OUTPUT_DIR/$logname"
  local container_script="$SQL_MOUNT/$script"
  local status=0

  {
    echo "Step:   $logname"
    echo "User:   $who"
    echo "Script: $script"
    echo
  } >"$log"

  # Stdin is closed so SQL*Plus cannot sit at the prompt after the script ends.
  compose exec -T "$SERVICE" sqlplus -L "$(conn_string "$who")" \
    "@$container_script" < /dev/null >>"$log" 2>&1 || status=$?

  if (( status != 0 )); then
    echo "FAILED: $logname (sqlplus exit $status), see $log" >&2
    return 1
  fi

  # Warnings and errors from dynamic SQL and PL/SQL compilation do not always
  # stop SQL*Plus, so the log is checked as well. ORA and SP2 errors start at
  # column one; SHOW ERRORS prints PLS codes after the LINE/COL columns, so
  # those are matched anywhere on the line.
  local err_pattern='^(ORA-[0-9]{5}:|SP2-[0-9]{4}:)|PLS-[0-9]{5}:|created with compilation errors'
  if (( allow_errors == 0 )) && grep -Eq "$err_pattern" "$log"; then
    echo "FAILED: $logname contains error lines, see $log" >&2
    grep -En "$err_pattern" "$log" >&2
    return 1
  fi

  echo "ok     $logname"
}

# start_sql <user> <script> <log name>
# Same contract as run_sql, but the session runs in the background so two
# sessions can hold locks at the same time. Pids are kept so run_all.sh can
# tear the sessions down when the run fails.
SQL_PIDS=()

start_sql() {
  local who=$1 script=$2 logname=$3
  local log="$OUTPUT_DIR/$logname"
  local container_script="$SQL_MOUNT/$script"
  local pid

  {
    echo "Step:   $logname"
    echo "User:   $who"
    echo "Script: $script"
    echo
  } >"$log"

  compose exec -T "$SERVICE" sqlplus -L "$(conn_string "$who")" \
    "@$container_script" < /dev/null >>"$log" 2>&1 &
  pid=$!

  SQL_PIDS+=("$pid")
  echo "start  $logname (pid $pid)"
}

# Kills any demo session that is still running, for example after a failed
# wait. The next run's reset step also terminates leftover sessions.
stop_sql_sessions() {
  local pid
  for pid in "${SQL_PIDS[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
}
