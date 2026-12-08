#!/usr/bin/env bash
# Runs the whole setup from a clean slate and captures the evidence logs.
set -euo pipefail

source "$(dirname "$0")/lib.sh"

trap stop_sql_sessions EXIT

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

# Parts i and j need two sessions at once, so they are started in the
# background and coordinated from here.
echo
echo "Running the blocking demonstration (part i) ..."
start_sql user1 sql/demos/i_blocking_session_a.sql 23_blocking_session_a.log
sleep 2
start_sql user2 sql/demos/i_blocking_session_b.sql 24_blocking_session_b.log
sleep 1
run_sql manager sql/demos/i_blocking_monitor.sql   25_blocking_monitor.log
a_pid=${SQL_PIDS[0]}
b_pid=${SQL_PIDS[1]}
wait "$a_pid"
wait "$b_pid"

echo
echo "Running the deadlock demonstration (part j) ..."
start_sql user1 sql/demos/j_deadlock_user1.sql 26_deadlock_user1.log
sleep 2
start_sql user2 sql/demos/j_deadlock_user2.sql 27_deadlock_user2.log
wait "${SQL_PIDS[2]}"
wait "${SQL_PIDS[3]}"

echo
echo "Setup finished. Logs are in output/."
