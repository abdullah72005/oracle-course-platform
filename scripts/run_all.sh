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
run_sql user1   sql/setup/05_user1_functions.sql    06_user1_functions.log
run_sql user1   sql/setup/06_user1_procedure.sql    07_user1_procedure.log
run_sql user1   sql/setup/07_user1_views.sql        08_user1_views.log
run_sql user1   sql/setup/08_user1_trigger.sql      09_user1_trigger.log
run_sql user1   sql/setup/09_user1_grants.sql       10_user1_grants.log
run_sql user2   sql/setup/10_user2_enrollments.sql  11_user2_enrollments.log
run_sql manager sql/setup/11_manager_alter_user.sql 12_manager_alter_user.log
run_sql dba     sql/checks/privileges_dba.sql       13_privileges_dba.log
run_sql user1   sql/checks/privileges_user1.sql     14_privileges_user1.log
run_sql user2   sql/checks/privileges_user2.sql     15_privileges_user2.log

# Part d, e, f, g, h and k demos.
run_sql user1   sql/demos/d_functions.sql           16_functions.log
run_sql user2   sql/demos/e_procedure.sql           17_procedure.log
run_sql user1   sql/demos/f_report.sql              18_report.log
run_sql user1   sql/demos/g_occupancy_query.sql     19_occupancy.log
run_sql user1   sql/demos/h_views.sql               20_views.log
run_sql user2   sql/demos/k_trigger.sql             21_trigger.log
run_sql user1   sql/demos/k_trigger_check.sql       22_trigger_check.log

echo
echo "Setup finished. Logs are in output/."
