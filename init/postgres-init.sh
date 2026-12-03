#!/bin/bash
# Runs once, when Postgres starts with an empty data folder. It makes Overwatch's database and logins
# (init/postgres.sql), and the application database of Overwatch's own Metabase.
set -euo pipefail
sed -e "s/\${password}/${OW_POSTGRES_PASSWORD}/g" -e "s/\${metabase_password}/${OW_POSTGRES_METABASE_PASSWORD}/g" \
    /install/postgres.sql | psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname postgres
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname postgres -v pw="$OW_METABASE_DB_PASSWORD" <<'SQL'
CREATE ROLE metabase LOGIN PASSWORD :'pw';
CREATE DATABASE metabase OWNER metabase;
SQL
