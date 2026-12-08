-- Part (i): blocking demo, session B. Runs as USER2, which holds UPDATE on
-- the enrollments table.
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
  DBMS_OUTPUT.PUT_LINE('SESSION_B_START ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

-- Give the monitor time to start polling before the row lock appears.
BEGIN
  DBMS_SESSION.SLEEP(2);
END;
/

BEGIN
  DBMS_OUTPUT.PUT_LINE('SESSION_B_UPDATE_START ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

-- The same row and value as session A: the statement waits until session A
-- commits, then reports that exactly one row changed.
UPDATE user1.enrollments
   SET status = 'COMPLETED'
 WHERE enrollid = (SELECT e.enrollid
                     FROM user1.enrollments e
                     JOIN user1.courses c ON c.courseid = e.courseid
                     JOIN user1.students s ON s.studentid = e.studentid
                    WHERE c.title = 'UI Design Principles'
                      AND s.phone = '0501110005');

BEGIN
  DBMS_OUTPUT.PUT_LINE('SESSION_B_UPDATE_END ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

COMMIT;

BEGIN
  DBMS_OUTPUT.PUT_LINE('SESSION_B_COMMIT_END ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/
