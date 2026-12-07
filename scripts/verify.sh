#!/usr/bin/env bash
# Checks the database state and the setup logs produced by run_all.sh.
set -euo pipefail

source "$(dirname "$0")/lib.sh"

fail() {
  echo "verify: $*" >&2
  exit 1
}

if [[ ! -d "$OUTPUT_DIR" ]] || ! compgen -G "$OUTPUT_DIR/*.log" >/dev/null; then
  fail "output/ is missing or empty; run bash scripts/run_all.sh first"
fi

required_logs=(
  01_reset.log
  02_dba_manager.log
  03_manager_users.log
  04_user1_schema.log
  05_user1_reference.log
  06_user1_functions.log
  07_user1_procedure.log
  08_user1_views.log
  09_user1_trigger.log
  10_user1_grants.log
  11_user2_enrollments.log
  12_manager_alter_user.log
  13_privileges_dba.log
  14_privileges_user1.log
  15_privileges_user2.log
  16_functions.log
  17_procedure.log
  18_report.log
  19_occupancy.log
  20_views.log
  21_trigger.log
  22_trigger_check.log
)
for log in "${required_logs[@]}"; do
  [[ -f "$OUTPUT_DIR/$log" ]] || fail "missing log $log"
done

# A run started from a terminal must not leave SQL*Plus waiting at the prompt.
# The FIFO below stands in for a terminal whose input never reaches end of file.
probe_dir=$(mktemp -d)
mkfifo "$probe_dir/stdin.fifo"
exec 3<>"$probe_dir/stdin.fifo"
probe_status=0
timeout 120 bash -c '
  source "$1/scripts/lib.sh"
  run_sql user1 sql/checks/privileges_user1.sql 27_stdin_check.log
' _ "$ROOT_DIR" <&3 || probe_status=$?
exec 3>&-
rm -rf "$probe_dir"
if (( probe_status == 124 )); then
  fail "run_sql blocked while stdin stayed open"
elif (( probe_status != 0 )); then
  fail "the stdin probe run failed"
fi
echo "verify: run_sql returns while stdin stays open"

# State checks live in SQL so they are not confused with the echoed scripts.
run_sql dba   tests/assert_setup.sql      23_assertions.log
run_sql user1 tests/constraint_checks.sql 24_constraint_checks.log
run_sql user1 tests/object_checks.sql     25_object_checks.log
run_sql user2 tests/procedure_checks.sql  26_procedure_checks.log

# Part (c): the manager session reports its own V$SESSION row with real values.
part_c_log="$OUTPUT_DIR/12_manager_alter_user.log"
grep -Eq '^MANAGER_USER[[:space:]]+[0-9]+[[:space:]]+[0-9]+' "$part_c_log" \
  || fail "part (c) log does not show MANAGER_USER with SID and SERIAL#"

# Each negative constraint check prints one PASS line with the Oracle error it
# expects. The expected labels and codes are not present as fixed text in the
# source, so these matches can only come from the output.
constraint_log="$OUTPUT_DIR/24_constraint_checks.log"
expect_constraint() {
  grep -Fq "PASS $1 -> $2" "$constraint_log" \
    || fail "constraint check did not pass: $1 ($2)"
}

expect_constraint 'courses.price <= 0' 'ORA-02290'
expect_constraint 'courses.capacity <= 0' 'ORA-02290'
expect_constraint 'enrollments.status not in the allowed list' 'ORA-02290'
expect_constraint 'students.phone duplicate' 'ORA-00001'
expect_constraint 'enrollments duplicate active pair' 'ORA-00001'
expect_constraint 'enrollments.courseid missing parent' 'ORA-02291'

pass_count=$(grep -c '^PASS ' "$constraint_log" || true)
[[ "$pass_count" -eq 6 ]] || fail "expected 6 passing constraint checks, found $pass_count"

# Every rule of the procedure must have failed with its documented code. The
# full "Expected failure: ORA-..." text is only produced at run time.
procedure_log="$OUTPUT_DIR/17_procedure.log"
for code in 20001 20002 20003 20004; do
  grep -Fq "Expected failure: ORA-$code" "$procedure_log" \
    || fail "procedure log has no expected failure for -$code"
done

# The report must print a real enrollment row for each status label. Matching
# the whole row also proves the IF/ELSIF/ELSE branch that produced it.
report_log="$OUTPUT_DIR/18_report.log"
report_row() {
  grep -Eq "$1" "$report_log" || fail "report log is missing a row: $2"
}

report_row \
  '^Omar Nasser +Oracle SQL Fundamentals +Databases +[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2} +450\.00 +ACTIVE +In progress$' \
  'ACTIVE / In progress'
report_row \
  '^Amina Haddad +Oracle SQL Fundamentals +Databases +[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2} +450\.00 +COMPLETED +Completed$' \
  'COMPLETED / Completed'
report_row \
  '^Nadia Fares +Data Visualisation +Design +[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2} +380\.00 +CANCELLED +Cancelled$' \
  'CANCELLED / Cancelled'

echo "verify: all checks passed"
