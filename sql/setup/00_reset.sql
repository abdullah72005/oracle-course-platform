-- Part a: remove everything the project created so the pipeline is re-runnable.
-- Runs as SYS in FREEPDB1.
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

DECLARE
  TYPE t_name_list IS TABLE OF VARCHAR2(30);
  v_users  t_name_list := t_name_list('USER2', 'USER1', 'MANAGER_USER');
  v_count  NUMBER;
  v_tries  NUMBER;
BEGIN
  -- A session left open by an earlier run can still hold locks, so terminate
  -- the project accounts before dropping them.
  FOR s IN (SELECT sid, serial#
              FROM v$session
             WHERE username IN ('USER1', 'USER2', 'MANAGER_USER')) LOOP
    BEGIN
      EXECUTE IMMEDIATE 'ALTER SYSTEM KILL SESSION ''' || s.sid || ',' || s.serial# || ''' IMMEDIATE';
      DBMS_OUTPUT.PUT_LINE('Killed session ' || s.sid || ',' || s.serial#);
    EXCEPTION
      WHEN OTHERS THEN
        -- A session that is busy when the kill arrives is marked for kill and
        -- ends shortly after, so it is not really left behind.
        IF SQLCODE = -31 THEN
          DBMS_OUTPUT.PUT_LINE('Session ' || s.sid || ',' || s.serial# || ' marked for kill');
        ELSE
          DBMS_OUTPUT.PUT_LINE('Session ' || s.sid || ',' || s.serial# || ' left running: ' || SQLERRM);
        END IF;
    END;
  END LOOP;

  FOR i IN 1 .. v_users.COUNT LOOP
    SELECT COUNT(*) INTO v_count FROM dba_users WHERE username = v_users(i);
    IF v_count = 0 THEN
      DBMS_OUTPUT.PUT_LINE('User ' || v_users(i) || ' does not exist');
    ELSE
      v_tries := 0;
      LOOP
        BEGIN
          EXECUTE IMMEDIATE 'DROP USER ' || v_users(i) || ' CASCADE';
          DBMS_OUTPUT.PUT_LINE('Dropped user ' || v_users(i));
          EXIT;
        EXCEPTION
          WHEN OTHERS THEN
            -- A killed session keeps the account connected for a moment.
            IF SQLCODE = -1940 AND v_tries < 10 THEN
              v_tries := v_tries + 1;
              DBMS_LOCK.SLEEP(1);
            ELSE
              RAISE;
            END IF;
        END;
      END LOOP;
    END IF;
  END LOOP;

  SELECT COUNT(*) INTO v_count FROM dba_roles WHERE role = 'MANAGER_ROLE';
  IF v_count = 0 THEN
    DBMS_OUTPUT.PUT_LINE('Role manager_role does not exist');
  ELSE
    EXECUTE IMMEDIATE 'DROP ROLE manager_role';
    DBMS_OUTPUT.PUT_LINE('Dropped role manager_role');
  END IF;
END;
/
