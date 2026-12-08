-- State checks for parts (a), (b) and (c). Runs as SYS and prints one PASS
-- line per check; the first failure raises an error and fails verify.sh.
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

DECLARE
  v_n      NUMBER;
  v_max    NUMBER;
  v_second NUMBER;
  v_winners NUMBER;
  v_all_lead    NUMBER;
  v_active_lead NUMBER;

  PROCEDURE pass_if(p_ok BOOLEAN, p_label VARCHAR2) IS
  BEGIN
    IF p_ok THEN
      DBMS_OUTPUT.PUT_LINE('PASS ' || p_label);
    ELSE
      RAISE_APPLICATION_ERROR(-20900, 'FAIL ' || p_label);
    END IF;
  END;
BEGIN
  SELECT COUNT(*) INTO v_n
    FROM dba_users
   WHERE username IN ('MANAGER_USER', 'USER1', 'USER2');
  pass_if(v_n = 3, 'manager_user, user1 and user2 exist');

  SELECT COUNT(*) INTO v_n FROM dba_roles WHERE role = 'MANAGER_ROLE';
  pass_if(v_n = 1, 'manager_role exists');

  SELECT COUNT(*) INTO v_n
    FROM dba_role_privs
   WHERE grantee = 'MANAGER_USER' AND granted_role = 'MANAGER_ROLE';
  pass_if(v_n = 1, 'manager_user holds manager_role');

  SELECT COUNT(*) INTO v_n
    FROM dba_sys_privs
   WHERE grantee = 'MANAGER_ROLE'
     AND privilege IN ('CREATE SESSION', 'CREATE USER', 'ALTER USER', 'GRANT ANY PRIVILEGE');
  pass_if(v_n = 4, 'manager_role has the four system privileges');

  SELECT COUNT(*) INTO v_n
    FROM dba_tab_privs
   WHERE grantee = 'MANAGER_ROLE' AND owner = 'SYS'
     AND table_name = 'V_$SESSION' AND privilege = 'SELECT';
  pass_if(v_n = 1, 'manager_role can read v$session');

  SELECT COUNT(*) INTO v_n
    FROM dba_sys_privs
   WHERE grantee = 'USER1' AND privilege = 'CREATE SESSION' AND admin_option = 'YES';
  pass_if(v_n = 1, 'user1 holds create session with admin option');

  SELECT COUNT(*) INTO v_n
    FROM dba_sys_privs
   WHERE grantee = 'USER2' AND privilege = 'CREATE SESSION';
  pass_if(v_n = 1, 'user2 can create a session');

  SELECT COUNT(*) INTO v_n
    FROM dba_tab_privs
   WHERE owner = 'USER1' AND table_name = 'COURSES'
     AND grantee = 'USER2' AND privilege = 'SELECT' AND grantable = 'YES';
  pass_if(v_n = 1, 'user2 holds select on courses with grant option');

  SELECT COUNT(*) INTO v_n
    FROM dba_tab_privs
   WHERE owner = 'USER1' AND table_name = 'COURSES'
     AND grantee = 'MANAGER_USER' AND grantor = 'USER2' AND privilege = 'SELECT';
  pass_if(v_n = 1, 'user2 passed the courses grant on to manager_user');

  SELECT COUNT(*) INTO v_n
    FROM dba_tab_privs
   WHERE owner = 'USER1' AND table_name = 'ENROLLMENTS'
     AND grantee = 'USER2' AND privilege = 'INSERT';
  pass_if(v_n = 1, 'user2 can insert enrollments');

  SELECT COUNT(*) INTO v_n
    FROM dba_tab_privs
   WHERE owner = 'USER1' AND table_name = 'ENROLLMENTS'
     AND grantee = 'USER2' AND privilege = 'UPDATE';
  pass_if(v_n = 1, 'user2 can update enrollments');

  SELECT COUNT(*) INTO v_n
    FROM dba_tab_privs
   WHERE owner = 'USER1' AND table_name = 'COURSES'
     AND grantee = 'USER2' AND privilege = 'UPDATE';
  pass_if(v_n = 1, 'user2 can update courses');

  SELECT COUNT(*) INTO v_n
    FROM dba_tab_privs
   WHERE owner = 'USER1' AND table_name = 'ENROLLMENTS_LOG'
     AND grantee = 'USER2' AND privilege = 'SELECT';
  pass_if(v_n = 1, 'user2 can read the enrollment log');

  SELECT COUNT(*) INTO v_n
    FROM dba_tab_privs
   WHERE owner = 'USER1' AND table_name = 'ENROLLMENTS_SEQ'
     AND grantee = 'USER2' AND privilege = 'SELECT';
  pass_if(v_n = 1, 'user2 can read the enrollment sequence');

  SELECT COUNT(*) INTO v_n
    FROM dba_objects
   WHERE owner IN ('MANAGER_USER', 'USER2')
     AND object_type IN ('TABLE', 'SEQUENCE', 'VIEW', 'PROCEDURE', 'FUNCTION', 'TRIGGER');
  pass_if(v_n = 0, 'the manager and user2 own no schema objects');

  SELECT COUNT(*) INTO v_n FROM user1.courses;
  pass_if(v_n >= 6, 'at least six courses');

  SELECT COUNT(*) INTO v_n FROM user1.students;
  pass_if(v_n >= 5, 'at least five students');

  SELECT COUNT(DISTINCT category) INTO v_n FROM user1.courses;
  pass_if(v_n >= 3, 'at least three course categories');

  SELECT COUNT(*) INTO v_n FROM user1.enrollments;
  pass_if(v_n >= 5, 'at least five enrollments');

  SELECT COUNT(DISTINCT status) INTO v_n FROM user1.enrollments;
  pass_if(v_n = 3, 'active, completed and cancelled rows all exist');

  SELECT COUNT(*) INTO v_n
    FROM user1.enrollments e
    JOIN user1.courses c ON c.courseid = e.courseid
   WHERE c.title = 'Data Visualisation' AND e.status = 'ACTIVE';
  pass_if(v_n = 2, 'the full course has exactly two active enrollments');

  SELECT capacity INTO v_n
    FROM user1.courses
   WHERE title = 'Data Visualisation';
  pass_if(v_n = 2, 'the full course has a capacity of two');

  SELECT COUNT(*) INTO v_n
    FROM user1.enrollments e
    JOIN user1.courses c ON c.courseid = e.courseid
   WHERE c.title = 'Data Visualisation' AND e.status = 'COMPLETED';
  pass_if(v_n >= 1, 'the full course also has a completed enrollment');

  SELECT MAX(cnt) INTO v_max
    FROM (SELECT COUNT(e.enrollid) AS cnt
            FROM user1.courses c
            LEFT JOIN user1.enrollments e
              ON e.courseid = c.courseid AND e.status <> 'CANCELLED'
           GROUP BY c.courseid);

  SELECT MAX(cnt) INTO v_second
    FROM (SELECT COUNT(e.enrollid) AS cnt
            FROM user1.courses c
            LEFT JOIN user1.enrollments e
              ON e.courseid = c.courseid AND e.status <> 'CANCELLED'
           GROUP BY c.courseid
          HAVING COUNT(e.enrollid) < v_max);

  pass_if(v_max - NVL(v_second, 0) >= 2, 'the leading course wins by at least two');

  SELECT COUNT(*) INTO v_winners
    FROM (SELECT COUNT(e.enrollid) AS cnt
            FROM user1.courses c
            LEFT JOIN user1.enrollments e
              ON e.courseid = c.courseid AND e.status <> 'CANCELLED'
           GROUP BY c.courseid
          HAVING COUNT(e.enrollid) = v_max);
  pass_if(v_winners = 1, 'only one course leads on non-cancelled enrollments');

  -- The seed rows have to make the cancelled-ignored rule visible: counting
  -- every row must name a different course than ignoring cancelled ones.
  SELECT courseid INTO v_all_lead
    FROM (SELECT c.courseid, COUNT(e.enrollid) AS cnt
            FROM user1.courses c
            LEFT JOIN user1.enrollments e ON e.courseid = c.courseid
           GROUP BY c.courseid
           ORDER BY COUNT(e.enrollid) DESC, c.courseid)
   WHERE ROWNUM = 1;

  SELECT courseid INTO v_active_lead
    FROM (SELECT c.courseid, COUNT(e.enrollid) AS cnt
            FROM user1.courses c
            LEFT JOIN user1.enrollments e
              ON e.courseid = c.courseid AND e.status <> 'CANCELLED'
           GROUP BY c.courseid
           ORDER BY COUNT(e.enrollid) DESC, c.courseid)
   WHERE ROWNUM = 1;

  pass_if(v_all_lead <> v_active_lead, 'cancelled rows change the leading course');

  SELECT COUNT(*) INTO v_n
    FROM dba_users
   WHERE username = 'USER2' AND account_status = 'OPEN';
  pass_if(v_n = 1, 'user2 is open after part (c)');

  SELECT COUNT(*) INTO v_n
    FROM dba_ts_quotas
   WHERE username = 'USER2' AND tablespace_name = 'USERS' AND max_bytes = 10485760;
  pass_if(v_n = 1, 'user2 has a 10M quota on users');

  -- The blocking and deadlock demos start background sessions. Both must be
  -- gone by the time the run finishes.
  SELECT COUNT(*) INTO v_n
    FROM v$session
   WHERE username IN ('USER1', 'USER2');
  pass_if(v_n = 0, 'the demos left no user1 or user2 session behind');
END;
/
