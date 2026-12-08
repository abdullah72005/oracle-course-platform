-- Part (j): deadlock demo, session User 2. Runs as USER2, which holds UPDATE
-- on both enrollments and courses.
-- Row R is the Python for Data Analysis course, row A is enrollment 8.
-- Both changes are rolled back, so the seed values survive.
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
  DBMS_OUTPUT.PUT_LINE('DEADLOCK_USER2_START ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

UPDATE user1.courses
   SET price = price + 25
 WHERE courseid = (SELECT courseid
                     FROM user1.courses
                    WHERE title = 'Python for Data Analysis');

BEGIN
  DBMS_OUTPUT.PUT_LINE('DEADLOCK_USER2_FIRST_UPDATE ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

-- User 1 asks for row R during this pause and starts waiting.
BEGIN
  DBMS_SESSION.SLEEP(7);
END;
/

-- User 1 holds row A, so this statement closes the cycle. One of the two
-- sessions is chosen as the victim and gets the deadlock error.
BEGIN
  DBMS_OUTPUT.PUT_LINE('DEADLOCK_USER2_SECOND_UPDATE_START ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

UPDATE user1.enrollments
   SET status = 'COMPLETED'
 WHERE enrollid = (SELECT e.enrollid
                     FROM user1.enrollments e
                     JOIN user1.courses c ON c.courseid = e.courseid
                     JOIN user1.students s ON s.studentid = e.studentid
                    WHERE c.title = 'Python for Data Analysis'
                      AND s.phone = '0501110004');

BEGIN
  DBMS_OUTPUT.PUT_LINE('DEADLOCK_USER2_SECOND_UPDATE_END ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/

-- Released either way: as the deadlock victim this ends the open transaction,
-- as the survivor it releases the first row after the other update completes.
ROLLBACK;

BEGIN
  DBMS_OUTPUT.PUT_LINE('DEADLOCK_USER2_ROLLBACK ' ||
    TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS.FF3'));
END;
/
