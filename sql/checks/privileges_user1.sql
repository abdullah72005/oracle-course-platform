-- Part a: USER1's own privileges and the grants it made. Runs as USER1.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

COLUMN privilege FORMAT A28
COLUMN admin_option FORMAT A12
COLUMN grantee FORMAT A15
COLUMN table_name FORMAT A20
COLUMN grantable FORMAT A10

-- CREATE SESSION carries ADMIN_OPTION = YES.
SELECT privilege, admin_option
  FROM user_sys_privs
 ORDER BY privilege;

SELECT grantee, table_name, privilege, grantable
  FROM user_tab_privs_made
 ORDER BY table_name, grantee, privilege;
