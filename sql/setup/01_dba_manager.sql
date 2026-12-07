-- Part a: create the manager role and the manager account. Runs as SYS in FREEPDB1.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

CREATE ROLE manager_role;

GRANT CREATE SESSION, CREATE USER, ALTER USER, GRANT ANY PRIVILEGE TO manager_role;

-- The manager reads V$SESSION for the part (c) identity query and later for
-- the blocking monitor.
GRANT SELECT ON sys.v_$session TO manager_role;

CREATE USER manager_user
  IDENTIFIED BY "ManagerLab2024"
  DEFAULT TABLESPACE users;

GRANT manager_role TO manager_user;

COLUMN grantee FORMAT A16
COLUMN granted_role FORMAT A16
COLUMN admin_option FORMAT A12
COLUMN role FORMAT A16
COLUMN authentication_type FORMAT A18

SELECT grantee, granted_role, admin_option
  FROM dba_role_privs
 WHERE grantee = 'MANAGER_USER';

SELECT role, authentication_type
  FROM dba_roles
 WHERE role = 'MANAGER_ROLE';
