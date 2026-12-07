-- Part k: trigger demo, writing side. Runs as USER2, which holds no INSERT
-- privilege on enrollments_log.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

-- Web Development Basics starts empty of enrollments, so this row does not
-- touch the full course or the ranking used by the functions.
INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Web Development Basics'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110006'),
        SYSDATE,
        (SELECT price FROM user1.courses WHERE title = 'Web Development Basics'),
        'ACTIVE');

UPDATE user1.enrollments
   SET status = 'COMPLETED'
 WHERE courseid = (SELECT courseid FROM user1.courses WHERE title = 'Web Development Basics')
   AND studentid = (SELECT studentid FROM user1.students WHERE phone = '0501110006');

COMMIT;

COLUMN student FORMAT A16
COLUMN course FORMAT A28
COLUMN status FORMAT A10
COLUMN amount FORMAT 99990.00

SELECT s.name AS student, c.title AS course, e.status, e.amount, e.enrolldate
  FROM user1.enrollments e
  JOIN user1.students s ON s.studentid = e.studentid
  JOIN user1.courses c ON c.courseid = e.courseid
 WHERE c.title = 'Web Development Basics';
