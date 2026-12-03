#!/usr/bin/env bash
# Demo helper. Runs against a monitored Metabase (a monitored-MB), not against Overwatch.
# It makes a new question and shares it with a public link. Overwatch then raises the "Public card" alert (rule 12a).
#
#   MB_URL=http://localhost:3000 MB_API_KEY=<admin API key>  scripts/simulate-public-link.sh
#   MB_URL=http://localhost:3000 MB_EMAIL=<admin> MB_PASSWORD=<pw>  scripts/simulate-public-link.sh
#   ... scripts/simulate-public-link.sh --cleanup <card id>     removes the public link and archives the demo question
#
# Needs: bash, curl, jq. The Metabase user must be an admin.
# Use a test or dev Metabase. The script turns on "public sharing" for the instance if it is off, and it leaves it on.
set -eu

: "${MB_URL:?set MB_URL, for example http://localhost:3000}"
MB_URL="${MB_URL%/}"
command -v jq >/dev/null || { echo "This script needs jq."; exit 1; }

# --- sign in -------------------------------------------------------------------------------------------------------
if [ -n "${MB_API_KEY:-}" ]; then
  AUTH=(-H "x-api-key: ${MB_API_KEY}")
elif [ -n "${MB_EMAIL:-}" ] && [ -n "${MB_PASSWORD:-}" ]; then
  sid="$(curl -fsS -H 'Content-Type: application/json' \
          -d "$(jq -n --arg u "$MB_EMAIL" --arg p "$MB_PASSWORD" '{username:$u,password:$p}')" \
          "$MB_URL/api/session" | jq -r .id | tr -d '\r')"
  [ -n "$sid" ] && [ "$sid" != null ] || { echo "Login failed."; exit 1; }
  AUTH=(-H "X-Metabase-Session: ${sid}")
else
  echo "Set MB_API_KEY, or set MB_EMAIL and MB_PASSWORD."; exit 1
fi

api() { # api METHOD PATH [JSON BODY]
  local method="$1" path="$2" body="${3:-}"
  if [ -n "$body" ]; then
    curl -fsS -X "$method" "${AUTH[@]}" -H 'Content-Type: application/json' -d "$body" "$MB_URL$path"
  else
    curl -fsS -X "$method" "${AUTH[@]}" "$MB_URL$path"
  fi
}

# --- cleanup mode --------------------------------------------------------------------------------------------------
if [ "${1:-}" = "--cleanup" ]; then
  id="${2:?give the card id, for example --cleanup 123}"
  api DELETE "/api/card/$id/public_link" >/dev/null || true
  api PUT "/api/card/$id" '{"archived":true}' >/dev/null
  echo "Removed the public link and archived card $id."
  exit 0
fi

# --- pick a database for the demo question ---------------------------------------------------------------------------
# The first real database (not the Metabase audit database) is enough. The question is only "select 1".
db_id="$(api GET /api/database | jq -r '[(.data // .)[] | select((.is_audit // false) | not)][0].id // empty' | tr -d '\r')"
[ -n "$db_id" ] || { echo "No database found in this Metabase. Add one first."; exit 1; }

# --- allow public links -----------------------------------------------------------------------------------------------
api PUT /api/setting/enable-public-sharing '{"value":true}' >/dev/null

# --- make a new question and share it ------------------------------------------------------------------------------------
stamp="$(date -u +%Y-%m-%d\ %H:%M:%S)"
card_body="$(jq -n --arg n "Overwatch demo ${stamp} UTC" --argjson db "$db_id" '{
  name: $n,
  display: "table",
  visualization_settings: {},
  dataset_query: {type: "native", database: $db, native: {query: "select 1 as demo"}}
}')"
card_id="$(api POST /api/card "$card_body" | jq -r .id | tr -d '\r')"
uuid="$(api POST "/api/card/$card_id/public_link" | jq -r .uuid | tr -d '\r')"
[ -n "$uuid" ] && [ "$uuid" != null ] || { echo "Could not make the public link."; exit 1; }

cat <<EOF

Done. Card $card_id is now shared with a public link:
  $MB_URL/public/question/$uuid

In Overwatch (http://localhost:8080):
  1. Wait about 2 minutes. Overwatch reads the Metabase once a minute, and then the detector runs.
  2. Open Incidents. Look for "Public card" (medium) for card $card_id.
     Open the instance too. The feed shows the same event.
  3. Reload the page. It does not refresh on its own.

To undo:  scripts/simulate-public-link.sh --cleanup $card_id
Run the script again for a new alert. Each run makes a new card, because Overwatch shows one alert
per card per week.
EOF
