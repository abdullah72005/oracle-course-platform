-- Part a: users, roles and privileges as the DBA sees them. Runs as SYS.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

COLUMN grantee FORMAT A15
COLUMN privilege FORMAT A28
COLUMN admin_option FORMAT A12
COLUMN granted_role FORMAT A16
COLUMN default_role FORMAT A12
COLUMN owner FORMAT A8
COLUMN table_name FORMAT A20
COLUMN grantor FORMAT A12
COLUMN grantable FORMAT A10
COLUMN username FORMAT A15
COLUMN account_status FORMAT A20
COLUMN default_tablespace FORMAT A18
COLUMN tablespace_name FORMAT A16
COLUMN max_bytes FORMAT 999999999999

-- System privileges, including the admin option held by USER1.
SELECT grantee, privilege, admin_option
  FROM dba_sys_privs
 WHERE grantee IN ('MANAGER_ROLE', 'MANAGER_USER', 'USER1', 'USER2')
 ORDER BY grantee, privilege;

SELECT grantee, granted_role, admin_option, default_role
  FROM dba_role_privs
 WHERE grantee IN ('MANAGER_ROLE', 'MANAGER_USER', 'USER1', 'USER2')
 ORDER BY grantee, granted_role;

-- Object privileges, including the grant option on courses.
SELECT grantee, owner, table_name, grantor, privilege, grantable
  FROM dba_tab_privs
 WHERE owner = 'USER1'
 ORDER BY table_name, grantee, privilege;

-- The manager's access to V$SESSION is granted as an object privilege on
-- SYS.V_$SESSION, so it appears here rather than in DBA_SYS_PRIVS.
SELECT grantee, owner, table_name, grantor, privilege, grantable
  FROM dba_tab_privs
 WHERE grantee = 'MANAGER_ROLE' AND table_name = 'V_$SESSION';

SELECT username, account_status, default_tablespace
  FROM dba_users
 WHERE username IN ('MANAGER_USER', 'USER1', 'USER2')
 ORDER BY username;

SELECT username, tablespace_name, max_bytes
  FROM dba_ts_quotas
 WHERE username IN ('MANAGER_USER', 'USER1', 'USER2')
 ORDER BY username, tablespace_name;
