-- Part f: printed enrollment report. Runs as USER1.
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

DECLARE
  v_count  NUMBER := 0;
  v_label  VARCHAR2(20);
BEGIN
  DBMS_OUTPUT.PUT_LINE(
    RPAD('Student', 16) || ' ' ||
    RPAD('Course', 28) || ' ' ||
    RPAD('Category', 14) || ' ' ||
    RPAD('Enrolled', 16) || ' ' ||
    LPAD('Amount', 9) || ' ' ||
    RPAD('Status', 10) || ' Label');

  FOR r IN (SELECT s.name AS student_name,
                   c.title AS course_title,
                   c.category,
                   e.enrolldate,
                   e.amount,
                   e.status
              FROM enrollments e
              JOIN students s ON s.studentid = e.studentid
              JOIN courses c ON c.courseid = e.courseid
             ORDER BY e.enrollid) LOOP
    IF r.status = 'ACTIVE' THEN
      v_label := 'In progress';
    ELSIF r.status = 'COMPLETED' THEN
      v_label := 'Completed';
    ELSIF r.status = 'CANCELLED' THEN
      v_label := 'Cancelled';
    ELSE
      v_label := 'Unknown status';
    END IF;

    DBMS_OUTPUT.PUT_LINE(
      RPAD(r.student_name, 16) || ' ' ||
      RPAD(r.course_title, 28) || ' ' ||
      RPAD(r.category, 14) || ' ' ||
      TO_CHAR(r.enrolldate, 'YYYY-MM-DD HH24:MI') || ' ' ||
      LPAD(TO_CHAR(r.amount, 'FM999990.00'), 9) || ' ' ||
      RPAD(r.status, 10) || ' ' || v_label);

    v_count := v_count + 1;
  END LOOP;

  DBMS_OUTPUT.PUT_LINE('Enrollments printed: ' || v_count);
END;
/
