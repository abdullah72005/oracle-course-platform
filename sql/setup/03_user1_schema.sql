-- Parts a and b: USER1 passes CREATE SESSION to USER2, then creates the
-- course platform schema. Runs as USER1.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

-- Uses the admin option received from the manager.
GRANT CREATE SESSION TO user2;

CREATE SEQUENCE courses_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE students_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE enrollments_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE enrollments_log_seq START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;

CREATE TABLE courses (
  courseid  NUMBER        DEFAULT courses_seq.NEXTVAL
                          CONSTRAINT courses_pk PRIMARY KEY,
  title     VARCHAR2(100) CONSTRAINT courses_title_nn NOT NULL
                          CONSTRAINT courses_title_uk UNIQUE,
  category  VARCHAR2(50)  CONSTRAINT courses_category_nn NOT NULL,
  price     NUMBER(10,2)  CONSTRAINT courses_price_nn NOT NULL
                          CONSTRAINT courses_price_ck CHECK (price > 0),
  capacity  NUMBER(5)     CONSTRAINT courses_capacity_nn NOT NULL
                          CONSTRAINT courses_capacity_ck CHECK (capacity > 0)
);

CREATE TABLE students (
  studentid  NUMBER        DEFAULT students_seq.NEXTVAL
                           CONSTRAINT students_pk PRIMARY KEY,
  name       VARCHAR2(100) CONSTRAINT students_name_nn NOT NULL,
  phone      VARCHAR2(20)  CONSTRAINT students_phone_nn NOT NULL
                           CONSTRAINT students_phone_uk UNIQUE
);

CREATE TABLE enrollments (
  enrollid   NUMBER        DEFAULT enrollments_seq.NEXTVAL
                           CONSTRAINT enrollments_pk PRIMARY KEY,
  courseid   NUMBER        CONSTRAINT enrollments_course_nn NOT NULL
                           CONSTRAINT enrollments_course_fk REFERENCES courses (courseid),
  studentid  NUMBER        CONSTRAINT enrollments_student_nn NOT NULL
                           CONSTRAINT enrollments_student_fk REFERENCES students (studentid),
  enrolldate DATE          DEFAULT SYSDATE
                           CONSTRAINT enrollments_date_nn NOT NULL,
  amount     NUMBER(10,2)  CONSTRAINT enrollments_amount_nn NOT NULL
                           CONSTRAINT enrollments_amount_ck CHECK (amount > 0),
  status     VARCHAR2(10)  DEFAULT 'ACTIVE'
                           CONSTRAINT enrollments_status_nn NOT NULL
                           CONSTRAINT enrollments_status_ck
                             CHECK (status IN ('ACTIVE', 'COMPLETED', 'CANCELLED'))
);

-- Audit rows are kept even when an enrollment is removed, so there is no
-- foreign key to enrollments here.
CREATE TABLE enrollments_log (
  logid      NUMBER       DEFAULT enrollments_log_seq.NEXTVAL
                          CONSTRAINT enrollments_log_pk PRIMARY KEY,
  enrollid   NUMBER       CONSTRAINT enrollments_log_enroll_nn NOT NULL,
  actiontype VARCHAR2(10) CONSTRAINT enrollments_log_action_nn NOT NULL
                          CONSTRAINT enrollments_log_action_ck
                            CHECK (actiontype IN ('INSERT', 'UPDATE')),
  actiontime TIMESTAMP    DEFAULT SYSTIMESTAMP
                          CONSTRAINT enrollments_log_time_nn NOT NULL
);

-- A student may hold one ACTIVE enrollment per course. Completed and cancelled
-- rows are outside the index and do not count.
CREATE UNIQUE INDEX enrollments_active_uk ON enrollments (
  CASE WHEN status = 'ACTIVE' THEN courseid END,
  CASE WHEN status = 'ACTIVE' THEN studentid END
);

-- Foreign-key indexes are standard practice: without them, a change to a
-- parent key takes a table-wide lock on the child table.
CREATE INDEX enrollments_course_ix ON enrollments (courseid);
CREATE INDEX enrollments_student_ix ON enrollments (studentid);

COLUMN table_name FORMAT A18
COLUMN constraint_name FORMAT A32
COLUMN constraint_type FORMAT A4

SELECT table_name, constraint_name, constraint_type
  FROM user_constraints
 WHERE table_name IN ('COURSES', 'STUDENTS', 'ENROLLMENTS', 'ENROLLMENTS_LOG')
   AND constraint_type IN ('P', 'U', 'C', 'R')
 ORDER BY table_name, constraint_name;
