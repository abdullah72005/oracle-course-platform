-- Negative checks for the table constraints. Runs as USER1. Every statement is
-- expected to fail with the stated Oracle error and is rolled back.
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

DECLARE
  v_code NUMBER;
  v_msg  VARCHAR2(400);

  PROCEDURE expect_fail(p_sql VARCHAR2, p_label VARCHAR2, p_expected NUMBER) IS
  BEGIN
    v_code := 0;
    v_msg  := 'no error';
    BEGIN
      EXECUTE IMMEDIATE p_sql;
    EXCEPTION
      WHEN OTHERS THEN
        v_code := SQLCODE;
        v_msg  := SQLERRM;
    END;
    ROLLBACK;

    IF v_code = p_expected THEN
      DBMS_OUTPUT.PUT_LINE('PASS ' || p_label || ' -> ' || v_msg);
    ELSIF v_code = 0 THEN
      RAISE_APPLICATION_ERROR(-20901, 'FAIL ' || p_label || ' was accepted');
    ELSE
      RAISE_APPLICATION_ERROR(-20902, 'FAIL ' || p_label || ' raised ' || v_msg);
    END IF;
  END;
BEGIN
  expect_fail(
    q'[INSERT INTO courses (title, category, price, capacity)
       VALUES ('Zero Price Course', 'Testing', 0, 10)]',
    'courses.price <= 0', -2290);

  expect_fail(
    q'[INSERT INTO courses (title, category, price, capacity)
       VALUES ('Zero Capacity Course', 'Testing', 100, 0)]',
    'courses.capacity <= 0', -2290);

  expect_fail(
    q'[INSERT INTO enrollments (courseid, studentid, amount, status)
       VALUES ((SELECT courseid FROM courses WHERE title = 'Web Development Basics'),
               (SELECT MIN(studentid) FROM students), 100, 'PENDING')]',
    'enrollments.status not in the allowed list', -2290);

  expect_fail(
    q'[INSERT INTO students (name, phone)
       VALUES ('Duplicate Phone', (SELECT phone FROM students WHERE studentid = 1))]',
    'students.phone duplicate', -1);

  expect_fail(
    q'[INSERT INTO enrollments (courseid, studentid, amount, status)
       VALUES ((SELECT courseid FROM courses WHERE title = 'Advanced PL/SQL'),
               (SELECT studentid FROM students WHERE phone = '0501110001'),
               100, 'ACTIVE')]',
    'enrollments duplicate active pair', -1);

  expect_fail(
    q'[INSERT INTO enrollments (courseid, studentid, amount, status)
       VALUES (999999, (SELECT MIN(studentid) FROM students), 100, 'ACTIVE')]',
    'enrollments.courseid missing parent', -2291);
END;
/
