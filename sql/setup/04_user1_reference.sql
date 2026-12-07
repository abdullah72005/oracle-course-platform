-- Part b: reference data. Runs as USER1.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

INSERT INTO courses (title, category, price, capacity) VALUES
  ('Oracle SQL Fundamentals', 'Databases', 450.00, 20);
INSERT INTO courses (title, category, price, capacity) VALUES
  ('Advanced PL/SQL', 'Databases', 520.00, 15);
INSERT INTO courses (title, category, price, capacity) VALUES
  ('Python for Data Analysis', 'Programming', 400.00, 12);
INSERT INTO courses (title, category, price, capacity) VALUES
  ('Web Development Basics', 'Programming', 350.00, 18);
INSERT INTO courses (title, category, price, capacity) VALUES
  ('UI Design Principles', 'Design', 300.00, 10);
-- Capacity 2 makes this the full course used by the enrolment tests.
INSERT INTO courses (title, category, price, capacity) VALUES
  ('Data Visualisation', 'Design', 380.00, 2);

INSERT INTO students (name, phone) VALUES ('Amina Haddad', '0501110001');
INSERT INTO students (name, phone) VALUES ('Omar Nasser', '0501110002');
INSERT INTO students (name, phone) VALUES ('Layla Mansour', '0501110003');
INSERT INTO students (name, phone) VALUES ('Yousef Karim', '0501110004');
INSERT INTO students (name, phone) VALUES ('Sara Idris', '0501110005');
INSERT INTO students (name, phone) VALUES ('Nadia Fares', '0501110006');
-- The next two students start without enrolments.
INSERT INTO students (name, phone) VALUES ('Hana Saleh', '0501110007');
INSERT INTO students (name, phone) VALUES ('Tariq Aziz', '0501110008');

COMMIT;

COLUMN courseid FORMAT 9990
COLUMN studentid FORMAT 9990
COLUMN title FORMAT A28
COLUMN name FORMAT A16
COLUMN category FORMAT A14
COLUMN price FORMAT 99990.00
COLUMN capacity FORMAT 9990
COLUMN phone FORMAT A12

SELECT c.courseid, c.title, c.category, c.price, c.capacity
  FROM courses c
 ORDER BY c.courseid;

SELECT s.studentid, s.name, s.phone
  FROM students s
 ORDER BY s.studentid;
