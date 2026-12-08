-- Part (i): blocking demo, third session. Runs as MANAGER_USER, which holds
-- SELECT on SYS.V_$SESSION through MANAGER_ROLE.
SET SERVEROUTPUT ON
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR CONTINUE

COLUMN username FORMAT A10
COLUMN sid FORMAT 99999
COLUMN serial# FORMAT 999999
COLUMN status FORMAT A8
COLUMN event FORMAT A34
COLUMN blocking_session FORMAT 99999
COLUMN session_role FORMAT A12

-- Poll until USER2 is visibly waiting on a row lock. The loop stops after
-- about twenty seconds, inside session A's fifteen-second hold plus connect
-- time, and says so when no wait appears.
DECLARE
  v_wait  NUMBER;
  v_polls NUMBER := 0;
BEGIN
  LOOP
    v_polls := v_polls + 1;
    SELECT COUNT(*)
      INTO v_wait
      FROM v$session
     WHERE username = 'USER2'
       AND event = 'enq: TX - row lock contention';
    EXIT WHEN v_wait > 0 OR v_polls >= 20;
    DBMS_SESSION.SLEEP(1);
  END LOOP;

  IF v_wait = 0 THEN
    DBMS_OUTPUT.PUT_LINE('MONITOR_TIMEOUT: no row lock wait appeared within 20 seconds');
  ELSE
    DBMS_OUTPUT.PUT_LINE('MONITOR_WAIT_SEEN after ' || v_polls || ' poll(s)');
  END IF;
END;
/

-- The whole picture from V$SESSION. A row is a BLOCKER when another project
-- session points at its SID, and a WAITING row is one that points elsewhere.
SELECT s.username,
       s.sid,
       s.serial#,
       s.status,
       s.event,
       s.blocking_session,
       CASE
         WHEN EXISTS (SELECT 1
                        FROM v$session b
                       WHERE b.blocking_session = s.sid
                         AND b.username IN ('USER1', 'USER2'))
           THEN 'BLOCKER'
         WHEN s.blocking_session IS NOT NULL
           THEN 'WAITING'
       END AS session_role
  FROM v$session s
 WHERE s.username IN ('USER1', 'USER2')
 ORDER BY s.username;

-- One line per session. The ids and the event name are read from V$SESSION,
-- so these lines cannot be produced by a script that did not observe the
-- wait.
DECLARE
  v_blocker_user    v$session.username%TYPE;
  v_blocker_sid     v$session.sid%TYPE;
  v_blocker_serial  v$session.serial#%TYPE;
  v_waiter_user     v$session.username%TYPE;
  v_waiter_sid      v$session.sid%TYPE;
  v_waiter_serial   v$session.serial#%TYPE;
  v_blocked_by      v$session.blocking_session%TYPE;
  v_waiter_event    v$session.event%TYPE;
BEGIN
  FOR r IN (SELECT s.username,
                   s.sid,
                   s.serial#,
                   s.event,
                   s.blocking_session,
                   CASE
                     WHEN EXISTS (SELECT 1
                                    FROM v$session b
                                   WHERE b.blocking_session = s.sid
                                     AND b.username IN ('USER1', 'USER2'))
                       THEN 'BLOCKER'
                     WHEN s.blocking_session IS NOT NULL
                       THEN 'WAITING'
                   END AS session_role
              FROM v$session s
             WHERE s.username IN ('USER1', 'USER2')) LOOP
    IF r.session_role = 'BLOCKER' THEN
      DBMS_OUTPUT.PUT_LINE('BLOCKER  ' || r.username ||
        ' SID=' || r.sid || ' SERIAL#=' || r.serial#);
      v_blocker_user := r.username;
      v_blocker_sid := r.sid;
      v_blocker_serial := r.serial#;
    ELSIF r.session_role = 'WAITING' THEN
      DBMS_OUTPUT.PUT_LINE('WAITING  ' || r.username ||
        ' SID=' || r.sid || ' SERIAL#=' || r.serial# ||
        ' BLOCKED_BY=' || r.blocking_session ||
        ' EVENT=' || r.event);
      v_waiter_user := r.username;
      v_waiter_sid := r.sid;
      v_waiter_serial := r.serial#;
      v_blocked_by := r.blocking_session;
      v_waiter_event := r.event;
    END IF;
  END LOOP;

  IF v_blocker_sid IS NOT NULL AND v_waiter_sid IS NOT NULL THEN
    DBMS_OUTPUT.PUT_LINE(v_waiter_user || ' (SID ' || v_waiter_sid ||
      ', SERIAL# ' || v_waiter_serial || ') is waiting on ' ||
      v_blocker_user || ' (SID ' || v_blocker_sid ||
      ', SERIAL# ' || v_blocker_serial || ')');
  ELSE
    DBMS_OUTPUT.PUT_LINE('MONITOR_TIMEOUT: could not label both sessions');
  END IF;
END;
/
