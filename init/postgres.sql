-- Overwatch's Postgres database and logins. init/postgres-init.sh fills in ${password} and ${metabase_password}
-- and runs this once. To run it yourself on another Postgres, replace them first.

CREATE ROLE overwatch LOGIN PASSWORD '${password}';
CREATE DATABASE overwatch OWNER overwatch;
CREATE ROLE overwatch_metabase LOGIN PASSWORD '${metabase_password}';
