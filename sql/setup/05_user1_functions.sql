-- Part d: the three reporting functions. Runs as USER1.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

-- Average amount paid for the courses of one category. Cancelled enrollments
-- are not revenue, so they are left out. An unknown category averages nothing.
CREATE OR REPLACE FUNCTION avg_enrollment_amount (p_category VARCHAR2)
  RETURN NUMBER IS
  v_avg NUMBER;
BEGIN
  SELECT AVG(e.amount)
    INTO v_avg
    FROM enrollments e
    JOIN courses c ON c.courseid = e.courseid
   WHERE UPPER(TRIM(c.category)) = UPPER(TRIM(p_category))
     AND e.status <> 'CANCELLED';
  RETURN NVL(v_avg, 0);
END;
/
SHOW ERRORS

-- Everything a student has actually paid, that is, the non-cancelled rows.
CREATE OR REPLACE FUNCTION total_paid_by_student (p_student_id NUMBER)
  RETURN NUMBER IS
  v_total NUMBER;
BEGIN
  SELECT SUM(e.amount)
    INTO v_total
    FROM enrollments e
   WHERE e.studentid = p_student_id
     AND e.status IN ('ACTIVE', 'COMPLETED');
  RETURN NVL(v_total, 0);
END;
/
SHOW ERRORS

-- Title of the course with the most non-cancelled enrollments. A tie goes to
-- the smallest course id, and a course with no enrollments returns null.
CREATE OR REPLACE FUNCTION most_enrolled_course
  RETURN VARCHAR2 IS
  v_title courses.title%TYPE;
BEGIN
  SELECT c.title
    INTO v_title
    FROM courses c
    JOIN (SELECT courseid, COUNT(*) AS cnt
            FROM enrollments
           WHERE status <> 'CANCELLED'
           GROUP BY courseid) t
      ON t.courseid = c.courseid
   ORDER BY t.cnt DESC, c.courseid ASC
   FETCH FIRST 1 ROW ONLY;
  RETURN v_title;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN NULL;
END;
/
SHOW ERRORS

COLUMN object_name FORMAT A26
COLUMN status FORMAT A8

SELECT object_name, status
  FROM user_objects
 WHERE object_type = 'FUNCTION'
 ORDER BY object_name;
