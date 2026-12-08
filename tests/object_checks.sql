-- State checks for parts d through k. Runs as USER1 after the demos.
-- Expected function values are derived by hand from the seed rows plus the
-- two rows the demos add:
--   enrollid 17: Advanced PL/SQL, Hana Saleh, 520.00, ACTIVE
--   enrollid 18: Web Development Basics, Nadia Fares, 350.00, COMPLETED
-- The blocking demo commits one ACTIVE -> COMPLETED change on the UI Design
-- Principles row for Sara Idris; the row stays non-cancelled, so the totals
-- below are unchanged. The deadlock demo rolls both of its changes back.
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
  v_student   NUMBER;
  v_status    VARCHAR2(10);
  v_max       NUMBER;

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

  -- Amina: 450.00 + 520.00 + 380.00; looked up by phone, like the demo does.
  SELECT studentid INTO v_student FROM students WHERE phone = '0501110001';
  expect_amount(total_paid_by_student(v_student), 1350, 'Amina total');
  -- Nadia: 380.00 completed plus the 350.00 trigger-demo row.
  SELECT studentid INTO v_student FROM students WHERE phone = '0501110006';
  expect_amount(total_paid_by_student(v_student), 730, 'Nadia total');
  SELECT studentid INTO v_student FROM students WHERE phone = '0501110008';
  expect_amount(total_paid_by_student(v_student), 0, 'student without enrolments total');

  v_title := most_enrolled_course;
  pass_if(v_title = 'Oracle SQL Fundamentals', 'most enrolled course is Oracle SQL Fundamentals');

  -- Tie-break: two extra completed rows raise Advanced PL/SQL to the same
  -- non-cancelled count as Oracle SQL Fundamentals. With two courses level at
  -- the top the function must pick the smaller course id. Everything here is
  -- rolled back before the rest of the checks.
  INSERT INTO enrollments (courseid, studentid, enrolldate, amount, status)
  SELECT c.courseid, s.studentid, SYSDATE, c.price, 'COMPLETED'
    FROM courses c, students s
   WHERE c.title = 'Advanced PL/SQL'
     AND s.phone IN ('0501110007', '0501110008');

  SELECT COUNT(*) INTO v_n
    FROM enrollments e
    JOIN courses c ON c.courseid = e.courseid
   WHERE c.title = 'Advanced PL/SQL' AND e.status <> 'CANCELLED';
  SELECT COUNT(*) INTO v_value
    FROM enrollments e
    JOIN courses c ON c.courseid = e.courseid
   WHERE c.title = 'Oracle SQL Fundamentals' AND e.status <> 'CANCELLED';
  SELECT MAX(cnt) INTO v_max
    FROM (SELECT COUNT(*) AS cnt
            FROM enrollments
           WHERE status <> 'CANCELLED'
           GROUP BY courseid);
  pass_if(v_n = v_value AND v_n = v_max,
          'the test rows put two courses level at the top');

  v_title := most_enrolled_course;
  pass_if(v_title = 'Oracle SQL Fundamentals', 'a tie goes to the smaller course id');

  ROLLBACK;

  v_title := most_enrolled_course;
  pass_if(v_title = 'Oracle SQL Fundamentals',
          'the rolled-back tie leaves the winner unchanged');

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
  pass_if(v_n = 1, 'user2 holds exactly one privilege on the log table');

  SELECT COUNT(*) INTO v_n
    FROM user_tab_privs_made
   WHERE table_name = 'ENROLLMENTS_LOG' AND grantee = 'USER2'
     AND privilege = 'SELECT';
  pass_if(v_n = 1, 'that privilege is select');

  -- Part (i): session A committed its ACTIVE -> COMPLETED change on the
  -- UI Design Principles row for Sara Idris.
  SELECT e.status INTO v_status
    FROM enrollments e
    JOIN courses c ON c.courseid = e.courseid
    JOIN students s ON s.studentid = e.studentid
   WHERE c.title = 'UI Design Principles'
     AND s.phone = '0501110005';
  pass_if(v_status = 'COMPLETED', 'the blocking demo left its row completed');

  -- Part (j): both deadlock updates were rolled back.
  SELECT e.status INTO v_status
    FROM enrollments e
    JOIN courses c ON c.courseid = e.courseid
    JOIN students s ON s.studentid = e.studentid
   WHERE c.title = 'Python for Data Analysis'
     AND s.phone = '0501110004';
  pass_if(v_status = 'ACTIVE', 'the deadlock left its enrollment unchanged');

  SELECT price INTO v_amount
    FROM courses
   WHERE title = 'Python for Data Analysis';
  expect_amount(v_amount, 400, 'the deadlock left the course price unchanged');
END;
/
