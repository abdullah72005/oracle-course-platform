-- Part g: extra query. Runs as USER1.
-- How full is each course, and what has it earned so far? A LEFT JOIN keeps
-- courses that have no enrollments in the result.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

COLUMN title FORMAT A28
COLUMN category FORMAT A14
COLUMN capacity FORMAT 9990
COLUMN active_count FORMAT 9990
COLUMN seats_left FORMAT 9990
COLUMN fill_pct FORMAT 9990.0
COLUMN revenue FORMAT 999990.00

SELECT c.title,
       c.category,
       c.capacity,
       COUNT(CASE WHEN e.status = 'ACTIVE' THEN 1 END) AS active_count,
       c.capacity - COUNT(CASE WHEN e.status = 'ACTIVE' THEN 1 END) AS seats_left,
       ROUND(100 * COUNT(CASE WHEN e.status = 'ACTIVE' THEN 1 END) / c.capacity, 1)
         AS fill_pct,
       NVL(SUM(CASE WHEN e.status <> 'CANCELLED' THEN e.amount END), 0) AS revenue
  FROM courses c
  LEFT JOIN enrollments e ON e.courseid = c.courseid
 GROUP BY c.title, c.category, c.capacity
 ORDER BY fill_pct DESC, c.title;
