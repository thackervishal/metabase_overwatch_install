-- Overwatch's ClickHouse database and logins. init/clickhouse-init.sh fills in ${database}, ${password} and
-- ${metabase_password} and runs this once. To run it yourself on another ClickHouse, replace them first.

CREATE DATABASE ${database};

CREATE USER overwatch IDENTIFIED BY '${password}' SETTINGS join_use_nulls = 1;
GRANT SHOW, SELECT, INSERT, ALTER, CREATE TABLE, CREATE VIEW, CREATE DICTIONARY, DROP TABLE, DROP VIEW,
      DROP DICTIONARY, TRUNCATE, dictGet ON ${database}.* TO overwatch;
GRANT CREATE FUNCTION, DROP FUNCTION, SYSTEM RELOAD DICTIONARY ON *.* TO overwatch;

CREATE USER overwatch_metabase IDENTIFIED BY '${metabase_password}' SETTINGS join_use_nulls = 1, readonly = 2;
GRANT SELECT, SHOW, dictGet ON ${database}.* TO overwatch_metabase;
GRANT SELECT ON system.processes TO overwatch_metabase;
