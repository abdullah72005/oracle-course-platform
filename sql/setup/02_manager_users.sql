-- Part a: the manager creates the owner and the data-entry user.
-- Runs as MANAGER_USER.
SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
SET TAB OFF
WHENEVER SQLERROR EXIT FAILURE

COLUMN granted_role FORMAT A16
COLUMN admin_option FORMAT A12
COLUMN default_role FORMAT A12

CREATE USER user1
  IDENTIFIED BY "User1Lab2024"
  DEFAULT TABLESPACE users;

CREATE USER user2
  IDENTIFIED BY "User2Lab2024"
  DEFAULT TABLESPACE users;

-- The admin option lets USER1 pass CREATE SESSION on to USER2. The remaining
-- privileges are granted directly because PL/SQL objects need direct grants.
GRANT CREATE SESSION TO user1 WITH ADMIN OPTION;

GRANT CREATE TABLE TO user1;
GRANT CREATE SEQUENCE TO user1;
GRANT CREATE VIEW TO user1;
GRANT CREATE PROCEDURE TO user1;
GRANT CREATE TRIGGER TO user1;

ALTER USER user1 QUOTA UNLIMITED ON users;

-- The manager cannot read DBA_USERS, so it confirms its own role instead.
SELECT granted_role, admin_option, default_role
  FROM user_role_privs;
