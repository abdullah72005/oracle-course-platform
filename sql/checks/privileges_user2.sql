-- Part a: what USER2 received and the grant it passed on. Runs as USER2.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

COLUMN privilege FORMAT A28
COLUMN admin_option FORMAT A12
COLUMN owner FORMAT A8
COLUMN table_name FORMAT A20
COLUMN grantor FORMAT A12
COLUMN grantable FORMAT A10
COLUMN grantee FORMAT A15
COLUMN tablespace_name FORMAT A16
COLUMN max_bytes FORMAT 999999999999

SELECT privilege, admin_option
  FROM user_sys_privs
 ORDER BY privilege;

SELECT owner, table_name, grantor, privilege, grantable
  FROM user_tab_privs_recd
 ORDER BY table_name, privilege;

-- ALL_TAB_PRIVS_MADE includes the grant USER2 made on USER1.COURSES.
SELECT grantee, table_name, privilege, grantable
  FROM all_tab_privs_made
 ORDER BY table_name, grantee;

SELECT tablespace_name, max_bytes
  FROM user_ts_quotas;
