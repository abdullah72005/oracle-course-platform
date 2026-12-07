-- Part h: the two views. Runs as USER1.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

COLUMN student_name FORMAT A16
COLUMN course_title FORMAT A28
COLUMN category FORMAT A14
COLUMN status FORMAT A10

SELECT * FROM v_enrollments_details ORDER BY enrollid;

COLUMN enrollment_count FORMAT 9990
COLUMN cancelled_count FORMAT 9990
COLUMN total_amount FORMAT 999990.00

SELECT * FROM v_enrollments_summary ORDER BY category;
