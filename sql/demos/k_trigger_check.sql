-- Part k: trigger demo, reading side. Runs as USER1, the log table owner.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

COLUMN actiontype FORMAT A10
COLUMN actiontime FORMAT A26

SELECT l.logid, l.enrollid, l.actiontype,
       TO_CHAR(l.actiontime, 'YYYY-MM-DD HH24:MI:SS.FF3') AS actiontime
  FROM enrollments_log l
 WHERE l.enrollid = (SELECT e.enrollid
                       FROM enrollments e
                       JOIN courses c ON c.courseid = e.courseid
                       JOIN students s ON s.studentid = e.studentid
                      WHERE c.title = 'Web Development Basics'
                        AND s.phone = '0501110006')
 ORDER BY l.logid;

-- USER2 writes the enrollment but only holds SELECT here; the trigger supplied
-- the INSERT rows above.
COLUMN grantee FORMAT A10
COLUMN privilege FORMAT A10
COLUMN grantable FORMAT A10

SELECT grantee, privilege, grantable
  FROM user_tab_privs_made
 WHERE table_name = 'ENROLLMENTS_LOG'
 ORDER BY grantee, privilege;
