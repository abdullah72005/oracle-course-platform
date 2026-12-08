# Online Course Platform: Oracle Database Project 20

This repository is the complete submission for Project 20, the Online Course
Platform. It creates the schema, users and privileges, runs every required
demonstration, and keeps the output as evidence.

A written handbook covering the design decisions, the full schema, every part
(a)–(k) with its captured output, and the operating instructions is at
[`report/Online-Course-Platform-Handbook.pdf`](report/Online-Course-Platform-Handbook.pdf).

The database runs from the pinned Docker image
`gvenzl/oracle-free:23.26.3-slim-faststart`. Every log committed under
[`results/`](results/) shows the banner of the server it ran on:
`Oracle AI Database 26ai Free Release 23.26.3.0.0 - Develop, Learn, and Run for
Free`. The SQL stays within 12c syntax so the scripts also run on 12c or 19c.
The only newer feature is `DBMS_SESSION.SLEEP`, used only by the automated
multi-session demos.

## Prerequisites and quick start

You need Docker with the Compose plugin, `bash`, and a network connection for
the first image pull. Start a clean run of the whole project:

```
bash scripts/run_all.sh
```

The script starts the container, waits for the database, resets the lab
accounts, creates and loads everything, and runs the demonstrations. Each step
writes a log to `output/`. A complete run takes a few minutes, mostly the first
container start. Check the result with:

```
bash scripts/verify.sh
```

The last line should be `verify: all checks passed`. `verify.sh` re-runs the
database state checks and inspects the logs, writing its own logs (`29` to `32`)
to `output/` as well.

For an interactive SQL*Plus session, run `bash scripts/sql.sh dba` (or
`manager`, `user1`, `user2`). To connect from SQL Developer, use host
`localhost`, port `1521`, service name `FREEPDB1`, and one of these accounts:

| User | Password | Notes |
| --- | --- | --- |
| `manager_user` | `ManagerLab2024` | Manager, holds `MANAGER_ROLE` |
| `user1` | `User1Lab2024` | Object owner |
| `user2` | `User2Lab2024` | Data entry |
| `sys` | `CourseLab2024` | Connect as `SYSDBA` |

The passwords are lab values and are not secrets.

## Project layout

```
docker-compose.yml        Oracle Database Free service and mounted folders
scripts/lib.sh            shared connection and logging helpers
scripts/run_all.sh        full clean run, writes output/*.log
scripts/verify.sh         state and log checks, writes more output logs
scripts/sql.sh            interactive SQL*Plus session as one lab user
sql/setup/                users, schema, seed data and object definitions
sql/checks/               data dictionary output for the privilege part
sql/demos/                the part (d) to (k) demonstrations
tests/                    SQL assertion and negative constraint checks
results/                  logs from one clean, passing run
output/                   logs from the latest run (ignored by git)
```

`output/` is created by `run_all.sh` and is not tracked.
[`results/`](results/) is a committed copy of one complete passing run.

## Users, roles and privileges

The project follows the required three-level setup: the DBA creates the role
and the manager, the manager creates the two project users, and User 1 creates
every object.

| Run by | Action | Log |
| --- | --- | --- |
| DBA | Creates `MANAGER_ROLE` with `CREATE SESSION`, `CREATE USER`, `ALTER USER`, `GRANT ANY PRIVILEGE` and `SELECT` on `SYS.V_$SESSION`; creates `MANAGER_USER` and grants the role | `02_dba_manager.log` |
| Manager | Creates `USER1` and `USER2` | `03_manager_users.log` |
| Manager | Grants `USER1` directly: `CREATE SESSION WITH ADMIN OPTION`, `CREATE TABLE`, `CREATE SEQUENCE`, `CREATE VIEW`, `CREATE PROCEDURE`, `CREATE TRIGGER`, and a quota on `USERS` | `03_manager_users.log` |
| User 1 | Uses the admin option to `GRANT CREATE SESSION TO user2` | `04_user1_schema.log` |
| User 1 | Grants `USER2`: `SELECT` on every project table, `INSERT` and `UPDATE` on `ENROLLMENTS`, `UPDATE` on `COURSES`, `EXECUTE` on the procedure, and `SELECT` on `COURSES WITH GRANT OPTION` | `10_user1_grants.log` |
| User 2 | Passes its `COURSES` select grant on to `MANAGER_USER`, showing the grant option | `11_user2_enrollments.log` |

The data dictionary output is in `13_privileges_dba.log`,
`14_privileges_user1.log` and `15_privileges_user2.log`. The admin option is
`ADMIN_OPTION = YES` on User 1's `CREATE SESSION` row in `14`. The grant option
is `GRANTABLE = YES` on the `COURSES` grant in `15`, and User 2's onward grant
appears under `ALL_TAB_PRIVS_MADE` there.

Part (c) is `12_manager_alter_user.log`: the manager locks and unlocks User 2,
changes its quota, and queries `V$SESSION` for its own username, SID and
`SERIAL#`. User 2 is open at the end.

## Schema

The three tables from the assignment are `COURSES`, `STUDENTS` and
`ENROLLMENTS (EnrollID, CourseID, StudentID, EnrollDate, Amount, Status)`.
`ENROLLMENTS` is the transaction table. It has foreign keys to both reference
tables, a status check for `ACTIVE`, `COMPLETED` and `CANCELLED`, positive
amount and capacity checks, and a unique phone on `STUDENTS`. `STATUS` also
defaults to `ACTIVE`.

### Additions to the given schema

No listed table or column was removed or renamed.

- **Four sequences** (`COURSES_SEQ`, `STUDENTS_SEQ`, `ENROLLMENTS_SEQ`,
  `ENROLLMENTS_LOG_SEQ`) generate primary keys through column defaults. They
  keep the scripts portable to older 12c installations and let the log table
  use the same style.
- **`ENROLLMENTS_LOG`** is the part (k) audit table with `LogID`, `EnrollID`,
  `ActionType` and `ActionTime` (a `TIMESTAMP` defaulting to `SYSTIMESTAMP`).
  It has no foreign key to `ENROLLMENTS`, so audit rows survive if an
  enrollment is ever removed.
- **`ENROLLMENTS_ACTIVE_UK`** is a function-based unique index on
  `(courseid, studentid)` for rows whose status is `ACTIVE`. It enforces one
  active enrollment per student per course without blocking a student from
  returning after a completed or cancelled attempt.
- **`ENROLLMENTS_COURSE_IX` and `ENROLLMENTS_STUDENT_IX`** index the two
  foreign keys. Without them, a change to a parent key takes a table-wide lock
  on the child table.
- **`GRANT SELECT ON ENROLLMENTS_SEQ TO user2`** is needed because User 2
  inserts without naming `EnrollID`, and the column default reads the sequence
  on User 2's behalf.
- **Error codes `-20003` and `-20004`** extend the procedure beyond the two
  required rules. They report a missing course and a missing student, so every
  input gets its own clear message.
- **The summary view splits the counts.** `V_ENROLLMENTS_SUMMARY` exposes
  `enrollment_count`, `cancelled_count` and `total_amount` separately. The
  functions ignore cancelled rows, so those rows are excluded from the count
  and revenue, and shown in their own column instead of being silently dropped.

## Part-by-part map

Every result log named here is committed under `results/`.

| Part | What it shows | Scripts | Runs as | Results |
| --- | --- | --- | --- | --- |
| (a) | Role, users, grants, admin and grant options, five rows | `sql/setup/01_dba_manager`, `02_manager_users`, `03_user1_schema`, `09_user1_grants`, `10_user2_enrollments`, `sql/checks/*` | DBA, Manager, User 1, User 2 | `02`, `03`, `04`, `10`, `11`, `13`, `14`, `15` |
| (b) | Tables, sequences, indexes, log table, seed data | `sql/setup/03_user1_schema`, `04_user1_reference`, `10_user2_enrollments` | User 1, User 2 | `04`, `05`, `11` |
| (c) | `ALTER USER` and the manager's own `V$SESSION` row | `sql/setup/11_manager_alter_user` | Manager | `12` |
| (d) | The three functions and their results | `sql/setup/05_user1_functions`, `sql/demos/d_functions` | User 1 | `06`, `16` |
| (e) | `ENROLL_STUDENT`, one success and one failure per rule | `sql/setup/06_user1_procedure`, `sql/demos/e_procedure` | User 1, User 2 | `07`, `17` |
| (f) | Cursor `FOR` loop report with status labels | `sql/demos/f_report` | User 1 | `18` |
| (g) | Extra query: seats left, fill percentage, revenue | `sql/demos/g_occupancy_query` | User 1 | `19` |
| (h) | `V_ENROLLMENTS_DETAILS` and `V_ENROLLMENTS_SUMMARY` | `sql/setup/07_user1_views`, `sql/demos/h_views` | User 1 | `08`, `20` |
| (i) | Blocking: one row held, another session waits, a third names both | `sql/demos/i_blocking_session_a`, `..._session_b`, `..._monitor` | User 1, User 2, Manager | `23`, `24`, `25` |
| (j) | Deadlock between an enrollment and a course, ending in rollback | `sql/demos/j_deadlock_user1`, `j_deadlock_user2` | User 1, User 2 | `26`, `27` |
| (k) | Trigger logging one insert and one update | `sql/setup/08_user1_trigger`, `sql/demos/k_trigger`, `k_trigger_check` | User 1, User 2 | `09`, `21`, `22` |

The state checks behind these results are `tests/assert_setup.sql`,
`tests/constraint_checks.sql`, `tests/object_checks.sql` and
`tests/procedure_checks.sql`, run by `verify.sh` and logged as `29` to `32`.

## Running the blocking and deadlock demos by hand

Open three windows with `bash scripts/sql.sh user1`, `bash scripts/sql.sh user2`
and `bash scripts/sql.sh manager`. The row ids refer to a fresh `run_all.sh`:
enrollment 9 is Sara Idris in UI Design Principles, enrollment 8 is Yousef
Karim in Python for Data Analysis, and course 3 is Python for Data Analysis.

### Blocking (part i)

1. User 1 updates one enrollment and does not commit:

   ```
   UPDATE enrollments SET status = 'COMPLETED' WHERE enrollid = 9;
   ```

   The row is locked. If the automated demo already ran, the value is already
   `COMPLETED`; the update still locks the row, which is all this step needs.

2. User 2 updates the same row:

   ```
   UPDATE user1.enrollments SET status = 'COMPLETED' WHERE enrollid = 9;
   ```

   The statement waits and prints nothing until step 4.

3. The Manager reads the two sessions, as the monitor script does:

   ```
   SELECT username, sid, serial#, status, event, blocking_session
     FROM v$session
    WHERE username IN ('USER1', 'USER2');
   ```

   User 2 shows `event = enq: TX - row lock contention` and User 1's SID in
   `blocking_session`. User 1 is the blocker; User 2 is waiting.

4. User 1 commits:

   ```
   COMMIT;
   ```

   User 2's update completes and prints `1 row updated.` Then User 2 commits.

### Deadlock (part j)

1. User 1 updates enrollment 8 and does not commit:

   ```
   UPDATE enrollments SET status = 'COMPLETED' WHERE enrollid = 8;
   ```

2. User 2 updates course 3 and does not commit:

   ```
   UPDATE user1.courses SET price = price + 25 WHERE courseid = 3;
   ```

3. User 1 updates course 3. It waits on User 2's course row:

   ```
   UPDATE courses SET price = price + 25 WHERE courseid = 3;
   ```

4. User 2 updates enrollment 8, which closes the cycle. Within a few seconds
   one session reports:

   ```
   ORA-00060: deadlock detected while waiting for resource
   ```

   Oracle rolls back only that statement, not the whole transaction.

5. Run `ROLLBACK;` in both windows. The course price and the enrollment status
   return to their seed values.

The automated versions use the same statements, print timestamp markers, and
pause with `DBMS_SESSION.SLEEP` to make the order reliable. The manual steps
need no sleep.

## Notes and limitations

- This is a lab project: the passwords are fixed in `scripts/lib.sh` and listed
  above.
- The scripts connect to the pluggable database `FREEPDB1`. In a container
  root, every user and role name must start with `C##`.
- `DBMS_SESSION.SLEEP` is 18c and later. It is confined to the automated
  multi-session demos; the schema, procedures and functions are 12c syntax.
- The first run pulls a large image and prepares a database: expect a
  multi-gigabyte download (about 6.5 GB on disk) and a slow first start. Later
  runs reuse the container volume.
- The blocking demo commits one `ACTIVE` to `COMPLETED` change on enrollment 9.
  That row stays non-cancelled, so the function values and the report rows the
  checks pin do not change. The deadlock demo rolls both changes back.
- SIDs, `SERIAL#` values and timestamps differ between runs.
- Direct inserts do not update capacity. Capacity is always counted from the
  current `ACTIVE` enrollments, so the procedure is the only place a seat is
  consumed.
