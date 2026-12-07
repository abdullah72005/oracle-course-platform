-- Part k: audit trigger for Enrollments. Runs as USER1.
-- The trigger fires with its owner's rights, so USER2 can write enrollments
-- without holding INSERT on the log table.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

CREATE OR REPLACE TRIGGER enrollments_log_trg
AFTER INSERT OR UPDATE ON enrollments
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    INSERT INTO enrollments_log (enrollid, actiontype)
    VALUES (:NEW.enrollid, 'INSERT');
  ELSIF UPDATING THEN
    INSERT INTO enrollments_log (enrollid, actiontype)
    VALUES (:NEW.enrollid, 'UPDATE');
  END IF;
END;
/
SHOW ERRORS

COLUMN object_name FORMAT A26
COLUMN status FORMAT A8

SELECT object_name, status
  FROM user_objects
 WHERE object_type = 'TRIGGER' AND object_name = 'ENROLLMENTS_LOG_TRG';
