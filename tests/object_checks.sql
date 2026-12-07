-- State checks for parts d, e, f, g, h and k. Runs as USER1 after the demos.
-- Expected function values are derived by hand from the seed rows plus the
-- two rows the demos add:
--   enrollid 17: Advanced PL/SQL, Hana Saleh, 520.00, ACTIVE
--   enrollid 18: Web Development Basics, Nadia Fares, 350.00, COMPLETED
-- The blocking demo later only changes a row from ACTIVE to COMPLETED, so the
-- non-cancelled totals below stay the same.
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

DECLARE
  v_n         NUMBER;
  v_value     NUMBER;
  v_amount    NUMBER;
  v_title     VARCHAR2(100);
  v_demo      NUMBER;

  PROCEDURE pass_if(p_ok BOOLEAN, p_label VARCHAR2) IS
  BEGIN
    IF p_ok THEN
      DBMS_OUTPUT.PUT_LINE('PASS ' || p_label);
    ELSE
      RAISE_APPLICATION_ERROR(-20910, 'FAIL ' || p_label);
    END IF;
  END;

  PROCEDURE expect_amount(p_actual NUMBER, p_expected NUMBER, p_label VARCHAR2) IS
  BEGIN
    pass_if(ABS(p_actual - p_expected) < 0.001, p_label || ' = ' || p_expected);
  END;
BEGIN
  SELECT COUNT(*) INTO v_n
    FROM user_objects
   WHERE status = 'INVALID';
  pass_if(v_n = 0, 'no invalid objects in the user1 schema');

  SELECT COUNT(*) INTO v_n FROM user_errors;
  pass_if(v_n = 0, 'user_errors is empty');

  SELECT COUNT(*) INTO v_n
    FROM user_objects
   WHERE object_type = 'FUNCTION'
     AND object_name IN ('AVG_ENROLLMENT_AMOUNT',
                         'TOTAL_PAID_BY_STUDENT',
                         'MOST_ENROLLED_COURSE')
     AND status = 'VALID';
  pass_if(v_n = 3, 'the three functions exist and are valid');

  SELECT COUNT(*) INTO v_n
    FROM user_objects
   WHERE object_type = 'PROCEDURE' AND object_name = 'ENROLL_STUDENT'
     AND status = 'VALID';
  pass_if(v_n = 1, 'enroll_student is valid');

  SELECT COUNT(*) INTO v_n
    FROM user_objects
   WHERE object_type = 'TRIGGER' AND object_name = 'ENROLLMENTS_LOG_TRG'
     AND status = 'VALID';
  pass_if(v_n = 1, 'the logging trigger is valid');

  SELECT COUNT(*) INTO v_n
    FROM user_objects
   WHERE object_type = 'VIEW'
     AND object_name IN ('V_ENROLLMENTS_DETAILS', 'V_ENROLLMENTS_SUMMARY')
     AND status = 'VALID';
  pass_if(v_n = 2, 'both views exist and are valid');

  -- Databases: 5 rows at 450.00 plus 3 rows at 520.00 = 3810.00 / 8.
  expect_amount(avg_enrollment_amount('Databases'), 476.25, 'average Databases');
  -- Programming: 400.00 plus 350.00 = 750.00 / 2.
  expect_amount(avg_enrollment_amount('programming'), 375, 'average Programming');
  -- Design: 300.00 plus 3 rows at 380.00 = 1440.00 / 4; cancelled ignored.
  expect_amount(avg_enrollment_amount(' DESIGN '), 360, 'average Design');
  expect_amount(avg_enrollment_amount('Marketing'), 0, 'unknown category average');

  -- Amina: 450.00 + 520.00 + 380.00.
  expect_amount(total_paid_by_student(1), 1350, 'Amina total');
  -- Nadia: 380.00 completed plus the 350.00 trigger-demo row.
  expect_amount(total_paid_by_student(6), 730, 'Nadia total');
  expect_amount(total_paid_by_student(8), 0, 'student without enrolments total');

  v_title := most_enrolled_course;
  pass_if(v_title = 'Oracle SQL Fundamentals', 'most enrolled course is Oracle SQL Fundamentals');

  -- Both views agree with a direct aggregate over the base tables.
  FOR r IN (SELECT * FROM v_enrollments_summary) LOOP
    SELECT COUNT(CASE WHEN e.status <> 'CANCELLED' THEN 1 END),
           COUNT(CASE WHEN e.status = 'CANCELLED' THEN 1 END),
           NVL(SUM(CASE WHEN e.status <> 'CANCELLED' THEN e.amount END), 0)
      INTO v_n, v_value, v_amount
      FROM courses c
      LEFT JOIN enrollments e ON e.courseid = c.courseid
     WHERE c.category = r.category
     GROUP BY c.category;

    pass_if(r.enrollment_count = v_n
            AND r.cancelled_count = v_value
            AND ABS(r.total_amount - v_amount) < 0.001,
            'summary row matches direct aggregate for ' || r.category);
  END LOOP;

  SELECT COUNT(*) INTO v_n
    FROM v_enrollments_details d
    JOIN enrollments e ON e.enrollid = d.enrollid
    JOIN students s ON s.studentid = e.studentid
    JOIN courses c ON c.courseid = e.courseid
   WHERE d.student_name = s.name
     AND d.course_title = c.title
     AND d.category = c.category;
  SELECT COUNT(*) INTO v_value FROM v_enrollments_details;
  pass_if(v_n = v_value, 'details view joins every enrollment to its student and course');

  SELECT e.enrollid INTO v_demo
    FROM enrollments e
    JOIN courses c ON c.courseid = e.courseid
    JOIN students s ON s.studentid = e.studentid
   WHERE c.title = 'Web Development Basics'
     AND s.phone = '0501110006';

  SELECT COUNT(*) INTO v_n
    FROM enrollments_log
   WHERE enrollid = v_demo AND actiontype = 'INSERT';
  pass_if(v_n = 1, 'trigger logged one INSERT for the demo enrollment');

  SELECT COUNT(*) INTO v_n
    FROM enrollments_log
   WHERE enrollid = v_demo AND actiontype = 'UPDATE';
  pass_if(v_n = 1, 'trigger logged one UPDATE for the demo enrollment');

  SELECT COUNT(*) INTO v_n
    FROM user_tab_privs_made
   WHERE table_name = 'ENROLLMENTS_LOG' AND grantee = 'USER2';
  pass_if(v_n = 1, 'user2 holds only the select grant on the log table');
END;
/
