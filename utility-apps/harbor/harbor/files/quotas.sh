#!/bin/sh
# Sets the storage limits of Harbor's projects. Lines of $QUOTAS: "<project> <GiB>".
set -eu
api="${API:-http://harbor-core/api/v2.0}"
ask() { curl --fail --silent --show-error --max-time 20 --retry 5 --retry-delay 5 --retry-connrefused \
  --user "admin:$HARBOR_ADMIN_PASSWORD" --header 'Content-Type: application/json' "$@"; }
storage() { ask "$api/quotas/$1" | sed -n 's/.*"hard":{"storage":\(-\{0,1\}[0-9]*\)}.*/\1/p'; }

printf '%s\n' "$QUOTAS" | while read -r project gib; do
  [ -n "$project" ] || continue
  id=$(ask "$api/projects/$project" | sed -n 's/.*"project_id":\([0-9]*\).*/\1/p')
  quota=$(ask "$api/quotas?reference=project&reference_id=$id" | sed -n 's/^\[{.*"hard":{[^}]*},"id":\([0-9]*\),.*/\1/p')
  [ -n "$id" ] && [ -n "$quota" ] || { echo "$project: no quota found"; exit 1; }
  want=$((gib * 1024 * 1024 * 1024)) was=$(storage "$quota")
  [ "$was" = "$want" ] || ask --request PUT --data "{\"hard\":{\"storage\":$want}}" "$api/quotas/$quota"
  now=$(storage "$quota")
  echo "$project: was $was, now $now"
  [ "$now" = "$want" ] || exit 1
done
