#!/bin/bash
# Runs once, when ClickHouse starts with an empty data folder. It makes Overwatch's database and logins
# (init/clickhouse.sql), with the passwords from .env.
set -euo pipefail
sed -e "s/\${database}/${OW_CLICKHOUSE_DATABASE:-overwatch}/g" \
    -e "s/\${password}/${OW_CLICKHOUSE_PASSWORD}/g" \
    -e "s/\${metabase_password}/${OW_CLICKHOUSE_METABASE_PASSWORD}/g" /install/clickhouse.sql |
  clickhouse client --user "$CLICKHOUSE_USER" --multiquery  # the admin password: CLICKHOUSE_PASSWORD, in the environment
