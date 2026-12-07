-- Part e: ENROLL_STUDENT. Runs as USER1.
-- Conditions and error codes:
--   -20001  the course is full (ACTIVE enrollments >= capacity)
--   -20002  the student already has an ACTIVE enrollment in this course
--   -20003  the course does not exist (added so every condition is checked)
--   -20004  the student does not exist (added for the same reason)
-- The procedure never commits; the calling block decides.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

CREATE OR REPLACE PROCEDURE enroll_student (
  p_course_id  NUMBER,
  p_student_id NUMBER
) IS
  v_price    courses.price%TYPE;
  v_capacity courses.capacity%TYPE;
  v_active   NUMBER;
  v_dupe     NUMBER;
  v_exists   NUMBER;
BEGIN
  -- The row lock makes the capacity check safe when two students try the
  -- last seat at the same moment.
  BEGIN
    SELECT price, capacity
      INTO v_price, v_capacity
      FROM courses
     WHERE courseid = p_course_id
       FOR UPDATE;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20003,
        'Course ' || p_course_id || ' does not exist');
  END;

  SELECT COUNT(*)
    INTO v_exists
    FROM students
   WHERE studentid = p_student_id;
  IF v_exists = 0 THEN
    RAISE_APPLICATION_ERROR(-20004,
      'Student ' || p_student_id || ' does not exist');
  END IF;

  SELECT COUNT(*)
    INTO v_active
    FROM enrollments
   WHERE courseid = p_course_id
     AND status = 'ACTIVE';
  IF v_active >= v_capacity THEN
    RAISE_APPLICATION_ERROR(-20001,
      'Course ' || p_course_id || ' is full: capacity ' || v_capacity);
  END IF;

  SELECT COUNT(*)
    INTO v_dupe
    FROM enrollments
   WHERE courseid = p_course_id
     AND studentid = p_student_id
     AND status = 'ACTIVE';
  IF v_dupe > 0 THEN
    RAISE_APPLICATION_ERROR(-20002,
      'Student ' || p_student_id || ' is already active in course ' || p_course_id);
  END IF;

  INSERT INTO enrollments (courseid, studentid, enrolldate, amount, status)
  VALUES (p_course_id, p_student_id, SYSDATE, v_price, 'ACTIVE');
END;
/
SHOW ERRORS

COLUMN object_name FORMAT A26
COLUMN status FORMAT A8

SELECT object_name, status
  FROM user_objects
 WHERE object_type = 'PROCEDURE' AND object_name = 'ENROLL_STUDENT';
