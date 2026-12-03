#!/usr/bin/env bash
# Makes .env (from .env.example) and overwatch.yaml (from overwatch.yaml.example), and fills in every empty secret with
# a random value. It never changes a value that is already set, so it is safe to run again.
#
#   scripts/make-env.sh
#
# You still set OW_LICENSE_TOKEN yourself. OW_ADMIN_EMAIL has a default (admin@example.com). The script prints the
# admin password once.
set -eu
cd "$(dirname "${BASH_SOURCE[0]}")/.."

[ -f .env ] || cp .env.example .env
[ -f overwatch.yaml ] || cp overwatch.yaml.example overwatch.yaml
chmod 644 overwatch.yaml   # the container runs as another user and must be able to read it
chmod 600 .env 2>/dev/null || true

random() { LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c "$1" || true; }

# Sets KEY to a random value of N characters, but only when KEY is empty. Prints the value when asked.
fill() {
  key="$1"; len="$2"
  if grep -qE "^${key}=$" .env; then
    value="$(random "$len")"
    sed -i.bak "s|^${key}=\$|${key}=${value}|" .env && rm -f .env.bak
    [ "${3:-}" = "show" ] && printf '%s\n' "$value"
  fi
  return 0
}

fill OW_ENCRYPTION_KEY 48
for k in OW_POSTGRES_ADMIN_PASSWORD OW_POSTGRES_PASSWORD OW_POSTGRES_METABASE_PASSWORD OW_METABASE_DB_PASSWORD \
         OW_CLICKHOUSE_ADMIN_PASSWORD OW_CLICKHOUSE_PASSWORD OW_CLICKHOUSE_METABASE_PASSWORD; do
  fill "$k" 32
done

admin_pw=""
if grep -qE '^OW_ADMIN_PASSWORD=$' .env; then admin_pw="$(fill OW_ADMIN_PASSWORD 20 show)"; fi

echo "Made .env and overwatch.yaml, and filled in the secrets."
[ -n "$admin_pw" ] && echo "Overwatch admin password (shown once, it is also in .env): $admin_pw"
echo
grep -qE '^OW_LICENSE_TOKEN=.+' .env || echo "Now edit .env and set OW_LICENSE_TOKEN to your Metabase Enterprise license token."
echo "Login email for Overwatch: $(grep '^OW_ADMIN_EMAIL=' .env | cut -d= -f2-)  (change OW_ADMIN_EMAIL in .env if you want another)"
echo "Then run:  docker compose up -d"
