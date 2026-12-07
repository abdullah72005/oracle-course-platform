-- Behaviour checks for ENROLL_STUDENT. Runs as USER2.
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

DECLARE
  v_course   NUMBER;
  v_student  NUMBER;
  v_price    NUMBER;
  v_amount   NUMBER;
  v_status   VARCHAR2(10);
  v_code     NUMBER;
  v_n        NUMBER;

  PROCEDURE pass_if(p_ok BOOLEAN, p_label VARCHAR2) IS
  BEGIN
    IF p_ok THEN
      DBMS_OUTPUT.PUT_LINE('PASS ' || p_label);
    ELSE
      RAISE_APPLICATION_ERROR(-20911, 'FAIL ' || p_label);
    END IF;
  END;
BEGIN
  SELECT courseid INTO v_course
    FROM user1.courses WHERE title = 'Data Visualisation';
  SELECT studentid INTO v_student
    FROM user1.students WHERE phone = '0501110008';

  v_code := 0;
  BEGIN
    user1.enroll_student(v_course, v_student);
  EXCEPTION
    WHEN OTHERS THEN
      v_code := SQLCODE;
  END;
  ROLLBACK;
  pass_if(v_code = -20001, 'a full course raises -20001');

  -- A successful call must not commit. The row is checked inside the
  -- transaction, then rolled back and expected to be gone.
  SELECT courseid INTO v_course
    FROM user1.courses WHERE title = 'Python for Data Analysis';
  SELECT studentid INTO v_student
    FROM user1.students WHERE phone = '0501110008';
  SELECT price INTO v_price
    FROM user1.courses WHERE courseid = v_course;

  user1.enroll_student(v_course, v_student);

  SELECT amount, status INTO v_amount, v_status
    FROM user1.enrollments
   WHERE courseid = v_course AND studentid = v_student;
  pass_if(ABS(v_amount - v_price) < 0.001 AND v_status = 'ACTIVE',
          'the procedure copies the price and activates the enrollment');

  ROLLBACK;

  SELECT COUNT(*) INTO v_n
    FROM user1.enrollments
   WHERE courseid = v_course AND studentid = v_student;
  pass_if(v_n = 0, 'the procedure leaves the commit to the caller');
END;
/
