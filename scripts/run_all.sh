#!/usr/bin/env bash
# Runs the whole setup from a clean slate and captures the evidence logs.
set -euo pipefail

source "$(dirname "$0")/lib.sh"

mkdir -p "$OUTPUT_DIR"
rm -f "$OUTPUT_DIR"/*.log

echo "Starting the Oracle container ..."
compose up -d --wait --wait-timeout 300
db_wait

run_sql dba     sql/setup/00_reset.sql              01_reset.log
run_sql dba     sql/setup/01_dba_manager.sql        02_dba_manager.log
run_sql manager sql/setup/02_manager_users.sql      03_manager_users.log
run_sql user1   sql/setup/03_user1_schema.sql       04_user1_schema.log
run_sql user1   sql/setup/04_user1_reference.sql    05_user1_reference.log
run_sql user1   sql/setup/05_user1_grants.sql       06_user1_grants.log
run_sql user2   sql/setup/06_user2_enrollments.sql  07_user2_enrollments.log
run_sql manager sql/setup/07_manager_alter_user.sql 08_manager_alter_user.log
run_sql dba     sql/checks/privileges_dba.sql       09_privileges_dba.log
run_sql user1   sql/checks/privileges_user1.sql     10_privileges_user1.log
run_sql user2   sql/checks/privileges_user2.sql     11_privileges_user2.log

echo
echo "Setup finished. Logs are in output/."
