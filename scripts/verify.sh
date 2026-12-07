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
  06_user1_grants.log
  07_user2_enrollments.log
  08_manager_alter_user.log
  09_privileges_dba.log
  10_privileges_user1.log
  11_privileges_user2.log
)
for log in "${required_logs[@]}"; do
  [[ -f "$OUTPUT_DIR/$log" ]] || fail "missing log $log"
done

# State checks live in SQL so they are not confused with the echoed scripts.
run_sql dba   tests/assert_setup.sql      12_assertions.log
run_sql user1 tests/constraint_checks.sql 13_constraint_checks.log

# Part (c): the manager session reports its own V$SESSION row with real values.
part_c_log="$OUTPUT_DIR/08_manager_alter_user.log"
grep -Eq '^MANAGER_USER[[:space:]]+[0-9]+[[:space:]]+[0-9]+' "$part_c_log" \
  || fail "part (c) log does not show MANAGER_USER with SID and SERIAL#"

# Each negative constraint check prints one PASS line with the Oracle error it
# expects. The expected labels and codes are not present as fixed text in the
# source, so these matches can only come from the output.
constraint_log="$OUTPUT_DIR/13_constraint_checks.log"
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

echo "verify: all checks passed"
