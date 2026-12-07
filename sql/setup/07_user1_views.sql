-- Part h: the two report views. Runs as USER1.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

CREATE OR REPLACE VIEW v_enrollments_details AS
SELECT e.enrollid,
       e.studentid,
       s.name AS student_name,
       e.courseid,
       c.title AS course_title,
       c.category,
       e.enrolldate,
       e.amount,
       e.status
  FROM enrollments e
  JOIN students s ON s.studentid = e.studentid
  JOIN courses c ON c.courseid = e.courseid;
/

CREATE OR REPLACE VIEW v_enrollments_summary AS
SELECT c.category,
       COUNT(CASE WHEN e.status <> 'CANCELLED' THEN 1 END) AS enrollment_count,
       COUNT(CASE WHEN e.status = 'CANCELLED' THEN 1 END) AS cancelled_count,
       NVL(SUM(CASE WHEN e.status <> 'CANCELLED' THEN e.amount END), 0) AS total_amount
  FROM courses c
  LEFT JOIN enrollments e ON e.courseid = c.courseid
 GROUP BY c.category;
/
-- Courses drive the join, so a category with no enrollments still reports
-- zero. Cancelled amounts are counted separately because they are not revenue.

COLUMN object_name FORMAT A26
COLUMN status FORMAT A8

SELECT object_name, status
  FROM user_objects
 WHERE object_type = 'VIEW' AND object_name LIKE 'V\_ENROLLMENTS\_%' ESCAPE '\'
 ORDER BY object_name;
