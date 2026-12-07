-- Part a: object privileges for the data-entry user. Runs as USER1.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

GRANT SELECT ON courses TO user2 WITH GRANT OPTION;
GRANT SELECT ON students TO user2;
GRANT SELECT, INSERT, UPDATE ON enrollments TO user2;
GRANT SELECT ON enrollments_log TO user2;
GRANT UPDATE ON courses TO user2;

-- USER2 calls the enrollment procedure.
GRANT EXECUTE ON enroll_student TO user2;

-- USER2 inserts with the column default, which reads this sequence.
GRANT SELECT ON enrollments_seq TO user2;

COLUMN grantee FORMAT A16
COLUMN table_name FORMAT A20
COLUMN privilege FORMAT A20
COLUMN grantable FORMAT A10

SELECT grantee, table_name, privilege, grantable
  FROM user_tab_privs_made
 ORDER BY table_name, grantee, privilege;
