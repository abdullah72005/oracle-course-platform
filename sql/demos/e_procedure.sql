-- Part e: ENROLL_STUDENT calls. Runs as USER2, which owns no objects.
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

COLUMN student FORMAT A16
COLUMN course FORMAT A28
COLUMN status FORMAT A10
COLUMN amount FORMAT 99990.00
COLUMN price FORMAT 99990.00

-- Case 1: a student with no enrollment takes a seat in a course with room.
DECLARE
  v_course  NUMBER;
  v_student NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('Case 1 (successful enrolment):');
  SELECT courseid INTO v_course
    FROM user1.courses WHERE title = 'Advanced PL/SQL';
  SELECT studentid INTO v_student
    FROM user1.students WHERE phone = '0501110007';
  user1.enroll_student(v_course, v_student);
  COMMIT;
END;
/

SELECT s.name AS student, c.title AS course, e.status,
       e.amount, c.price, e.enrolldate
  FROM user1.enrollments e
  JOIN user1.students s ON s.studentid = e.studentid
  JOIN user1.courses c ON c.courseid = e.courseid
 WHERE s.phone = '0501110007';

-- Case 2: Data Visualisation holds two ACTIVE rows for a capacity of two.
DECLARE
  v_course  NUMBER;
  v_student NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('Case 2 (course full):');
  SELECT courseid INTO v_course
    FROM user1.courses WHERE title = 'Data Visualisation';
  SELECT studentid INTO v_student
    FROM user1.students WHERE phone = '0501110008';
  user1.enroll_student(v_course, v_student);
  DBMS_OUTPUT.PUT_LINE('Case 2 unexpectedly succeeded');
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Expected failure: ' || SQLERRM);
END;
/

-- Case 3: the same student and course as case 1, so the active row blocks it.
DECLARE
  v_course  NUMBER;
  v_student NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('Case 3 (duplicate active enrolment):');
  SELECT courseid INTO v_course
    FROM user1.courses WHERE title = 'Advanced PL/SQL';
  SELECT studentid INTO v_student
    FROM user1.students WHERE phone = '0501110007';
  user1.enroll_student(v_course, v_student);
  DBMS_OUTPUT.PUT_LINE('Case 3 unexpectedly succeeded');
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Expected failure: ' || SQLERRM);
END;
/

-- Case 4: no course with that id.
DECLARE
  v_student NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('Case 4 (missing course):');
  SELECT studentid INTO v_student
    FROM user1.students WHERE phone = '0501110007';
  user1.enroll_student(999, v_student);
  DBMS_OUTPUT.PUT_LINE('Case 4 unexpectedly succeeded');
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Expected failure: ' || SQLERRM);
END;
/

-- Case 5: no student with that id.
DECLARE
  v_course NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('Case 5 (missing student):');
  SELECT courseid INTO v_course
    FROM user1.courses WHERE title = 'Python for Data Analysis';
  user1.enroll_student(v_course, 999);
  DBMS_OUTPUT.PUT_LINE('Case 5 unexpectedly succeeded');
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Expected failure: ' || SQLERRM);
END;
/
