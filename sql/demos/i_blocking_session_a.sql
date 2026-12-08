-- Part (i): blocking demo, session A. Runs as USER1, the table owner.
-- The row is enrollment 9: Sara Idris (0501110005) in UI Design Principles.
-- It is ACTIVE, it is not on the capacity-2 Data Visualisation course, and it
-- is none of the three rows the report check pins, so the committed
-- ACTIVE -> COMPLETED change leaves every expected value as it was.
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR CONTINUE

COLUMN session_user FORMAT A14
COLUMN sid FORMAT 99999

SELECT SYS_CONTEXT('USERENV', 'SESSION_USER') AS session_user,
       SYS_CONTEXT('USERENV', 'SID') AS sid
  FROM dual;

BEGIN
  DBMS_OUTPUT.PUT_LINE('SESSION_A_START ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

UPDATE enrollments
   SET status = 'COMPLETED'
 WHERE enrollid = (SELECT e.enrollid
                     FROM enrollments e
                     JOIN courses c ON c.courseid = e.courseid
                     JOIN students s ON s.studentid = e.studentid
                    WHERE c.title = 'UI Design Principles'
                      AND s.phone = '0501110005');

BEGIN
  DBMS_OUTPUT.PUT_LINE('SESSION_A_UPDATE_END ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

-- Hold the row lock long enough for session B to wait on it and for the
-- monitor to read the wait from V$SESSION. The lock is released on commit.
BEGIN
  DBMS_SESSION.SLEEP(15);
END;
/

-- Print the commit time, then commit. The lock is released inside the COMMIT,
-- so session B can only finish its update after this point.
BEGIN
  DBMS_OUTPUT.PUT_LINE('SESSION_A_COMMIT_TIME ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

COMMIT;
