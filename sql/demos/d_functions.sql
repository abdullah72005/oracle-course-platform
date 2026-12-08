-- Part d: function results. Runs as USER1.
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

COLUMN category FORMAT A18
COLUMN avg_amount FORMAT 999990.00
COLUMN student_label FORMAT A22

-- The category comparison is case-insensitive and ignores surrounding spaces.
SELECT 'Databases' AS category,
       avg_enrollment_amount('Databases') AS avg_amount
  FROM dual
UNION ALL
SELECT 'Programming',
       avg_enrollment_amount('Programming')
  FROM dual
UNION ALL
SELECT 'Design',
       avg_enrollment_amount('Design')
  FROM dual
UNION ALL
SELECT ' databases ',
       avg_enrollment_amount(' databases ')
  FROM dual
UNION ALL
SELECT 'Unknown category',
       avg_enrollment_amount('Marketing')
  FROM dual;

COLUMN student_label FORMAT A22
COLUMN total_paid FORMAT 999990.00

-- The name and the id come from the same row, so a label can never drift
-- away from the student it reports.
SELECT s.name AS student_label,
       total_paid_by_student(s.studentid) AS total_paid
  FROM students s
 WHERE s.phone = '0501110001';

SELECT s.name AS student_label,
       total_paid_by_student(s.studentid) AS total_paid
  FROM students s
 WHERE s.phone = '0501110006';

SELECT s.name || ' (no rows)' AS student_label,
       total_paid_by_student(s.studentid) AS total_paid
  FROM students s
 WHERE s.phone = '0501110008';

COLUMN most_enrolled FORMAT A30

SELECT most_enrolled_course AS most_enrolled
  FROM dual;

-- Counts behind the winner: counting every row puts Data Visualisation on
-- top, while the function ignores the cancelled rows and returns Oracle SQL
-- Fundamentals instead.
COLUMN title FORMAT A28
COLUMN all_rows FORMAT 9990
COLUMN counted_rows FORMAT 9990

SELECT c.title,
       COUNT(e.enrollid) AS all_rows,
       COUNT(CASE WHEN e.status <> 'CANCELLED' THEN 1 END) AS counted_rows
  FROM courses c
  LEFT JOIN enrollments e ON e.courseid = c.courseid
 GROUP BY c.title
 ORDER BY counted_rows DESC, all_rows DESC, c.title;
