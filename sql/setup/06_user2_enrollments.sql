-- Parts a and b: User 2 enters the enrolment rows and passes on its SELECT
-- grant on courses. Runs as USER2.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

-- Oracle SQL Fundamentals: five live rows. It stays the busiest course once
-- cancelled rows are left out, which is what the functions must return.
INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Oracle SQL Fundamentals'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110001'),
        SYSDATE - 90,
        (SELECT price FROM user1.courses WHERE title = 'Oracle SQL Fundamentals'),
        'COMPLETED');

INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Oracle SQL Fundamentals'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110002'),
        SYSDATE - 40,
        (SELECT price FROM user1.courses WHERE title = 'Oracle SQL Fundamentals'),
        'ACTIVE');

INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Oracle SQL Fundamentals'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110003'),
        SYSDATE - 35,
        (SELECT price FROM user1.courses WHERE title = 'Oracle SQL Fundamentals'),
        'ACTIVE');

INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Oracle SQL Fundamentals'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110004'),
        SYSDATE - 20,
        (SELECT price FROM user1.courses WHERE title = 'Oracle SQL Fundamentals'),
        'ACTIVE');

INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Oracle SQL Fundamentals'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110005'),
        SYSDATE - 10,
        (SELECT price FROM user1.courses WHERE title = 'Oracle SQL Fundamentals'),
        'ACTIVE');

-- Advanced PL/SQL.
INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Advanced PL/SQL'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110001'),
        SYSDATE - 30,
        (SELECT price FROM user1.courses WHERE title = 'Advanced PL/SQL'),
        'ACTIVE');

INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Advanced PL/SQL'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110002'),
        SYSDATE - 120,
        (SELECT price FROM user1.courses WHERE title = 'Advanced PL/SQL'),
        'COMPLETED');

-- Python for Data Analysis.
INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Python for Data Analysis'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110004'),
        SYSDATE - 15,
        (SELECT price FROM user1.courses WHERE title = 'Python for Data Analysis'),
        'ACTIVE');

-- UI Design Principles.
INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'UI Design Principles'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110005'),
        SYSDATE - 8,
        (SELECT price FROM user1.courses WHERE title = 'UI Design Principles'),
        'ACTIVE');

-- Data Visualisation is full: two ACTIVE rows for a capacity of two. The
-- completed row shows that capacity only counts active enrolments.
INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Data Visualisation'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110003'),
        SYSDATE - 25,
        (SELECT price FROM user1.courses WHERE title = 'Data Visualisation'),
        'ACTIVE');

INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Data Visualisation'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110001'),
        SYSDATE - 22,
        (SELECT price FROM user1.courses WHERE title = 'Data Visualisation'),
        'ACTIVE');

INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Data Visualisation'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110006'),
        SYSDATE - 60,
        (SELECT price FROM user1.courses WHERE title = 'Data Visualisation'),
        'COMPLETED');

-- Four cancelled rows on the same course. Counting every row makes Data
-- Visualisation the most enrolled course, while the functions, which ignore
-- cancelled enrolments, still name Oracle SQL Fundamentals. The difference is
-- what proves the rule is applied.
INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Data Visualisation'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110006'),
        SYSDATE - 75,
        (SELECT price FROM user1.courses WHERE title = 'Data Visualisation'),
        'CANCELLED');

INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Data Visualisation'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110002'),
        SYSDATE - 50,
        (SELECT price FROM user1.courses WHERE title = 'Data Visualisation'),
        'CANCELLED');

INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Data Visualisation'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110004'),
        SYSDATE - 45,
        (SELECT price FROM user1.courses WHERE title = 'Data Visualisation'),
        'CANCELLED');

INSERT INTO user1.enrollments (courseid, studentid, enrolldate, amount, status)
VALUES ((SELECT courseid FROM user1.courses WHERE title = 'Data Visualisation'),
        (SELECT studentid FROM user1.students WHERE phone = '0501110005'),
        SYSDATE - 40,
        (SELECT price FROM user1.courses WHERE title = 'Data Visualisation'),
        'CANCELLED');

COMMIT;

-- Use the grant option so the DBA can see an onward grant in USER_TAB_PRIVS_MADE.
GRANT SELECT ON user1.courses TO manager_user;

COLUMN enrollid FORMAT 9990
COLUMN student FORMAT A15
COLUMN course FORMAT A28
COLUMN category FORMAT A12
COLUMN enrolldate FORMAT A11
COLUMN amount FORMAT 99990.00
COLUMN status FORMAT A10

SELECT e.enrollid, s.name AS student, c.title AS course, c.category,
       e.enrolldate, e.amount, e.status
  FROM user1.enrollments e
  JOIN user1.students s ON s.studentid = e.studentid
  JOIN user1.courses c ON c.courseid = e.courseid
 ORDER BY e.enrollid;

COLUMN grantee FORMAT A16
COLUMN table_name FORMAT A20
COLUMN privilege FORMAT A20
COLUMN grantable FORMAT A10

-- ALL_TAB_PRIVS_MADE includes grants USER2 made on another schema's tables.
SELECT grantee, table_name, privilege, grantable
  FROM all_tab_privs_made
 ORDER BY table_name, grantee;
