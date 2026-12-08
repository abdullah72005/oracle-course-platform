-- Part (j): deadlock demo, session User 1. Runs as USER1.
-- Row A is enrollment 8, Yousef Karim (0501110004) in Python for Data
-- Analysis. Row R is the Python for Data Analysis course. Both changes are
-- rolled back, so the seed values survive.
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
  DBMS_OUTPUT.PUT_LINE('DEADLOCK_USER1_START ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

UPDATE enrollments
   SET status = 'COMPLETED'
 WHERE enrollid = (SELECT e.enrollid
                     FROM enrollments e
                     JOIN courses c ON c.courseid = e.courseid
                     JOIN students s ON s.studentid = e.studentid
                    WHERE c.title = 'Python for Data Analysis'
                      AND s.phone = '0501110004');

BEGIN
  DBMS_OUTPUT.PUT_LINE('DEADLOCK_USER1_FIRST_UPDATE ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

-- User 2 starts two seconds after this session and needs time to take row R.
BEGIN
  DBMS_SESSION.SLEEP(6);
END;
/

-- Row R is held by User 2 by now, so this statement waits and starts the
-- cycle.
BEGIN
  DBMS_OUTPUT.PUT_LINE('DEADLOCK_USER1_SECOND_UPDATE_START ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

UPDATE courses
   SET price = price + 25
 WHERE courseid = (SELECT courseid
                     FROM courses
                    WHERE title = 'Python for Data Analysis');

BEGIN
  DBMS_OUTPUT.PUT_LINE('DEADLOCK_USER1_SECOND_UPDATE_END ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

-- Released either way: as the deadlock victim this ends the open transaction,
-- as the survivor it releases the first row after the other update completes.
ROLLBACK;

BEGIN
  DBMS_OUTPUT.PUT_LINE('DEADLOCK_USER1_ROLLBACK ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/
