#!/usr/bin/env bash
set -Eeuo pipefail
export PATH="/usr/local/bin:/opt/homebrew/bin:$PATH"

root="$HOME/Developer/Source-Point/Institute Management System"
config="$HOME/.config/newrelic"
export NEW_RELIC_APM_ENV_FILE="$config/apm.env"
export NEW_RELIC_SQUID_CONFIG_FILE="$config/institute-squid.conf"
test -r "$NEW_RELIC_APM_ENV_FILE"
test -r "$root/.env"
install -m 644 infrastructure/newrelic/squid.conf "$NEW_RELIC_SQUID_CONFIG_FILE"

compose=(docker compose --project-name sourcepoint-institute --env-file "$root/.env" -f docker-compose.prod.yml)
network=sourcepoint-institute_newrelic_telemetry
old_proxy=sourcepoint-institute-newrelic-egress-proxy-runtime
"${compose[@]}" config --quiet
docker network inspect "$network" --format '{{.Internal}}' | grep -qx true

if docker inspect --format '{{json .NetworkSettings.Networks}}' "$old_proxy" 2>/dev/null | grep -q "\"$network\""; then
  docker network disconnect "$network" "$old_proxy"
  trap 'status=$?; trap - EXIT; if (( status )); then "${compose[@]}" stop newrelic-egress-proxy || true; docker network connect --alias newrelic-egress-proxy "$network" "$old_proxy" || true; fi; exit "$status"' EXIT
fi

"${compose[@]}" up -d --no-deps --wait --wait-timeout 70 newrelic-egress-proxy
docker exec -i sourcepoint-institute-backend-1 python - <<'PY'
import os
from urllib.error import HTTPError
from urllib.request import ProxyHandler, build_opener

address = f"http://{os.environ['NEW_RELIC_PROXY_HOST']}:{os.environ['NEW_RELIC_PROXY_PORT']}"
opener = build_opener(ProxyHandler({"https": address}))
try:
    with opener.open("https://collector.newrelic.com/", timeout=10) as response:
        print(f"New Relic collector TLS connection returned HTTP {response.status}.")
except HTTPError as error:
    if not 400 <= error.code < 500 or error.code == 407:
        raise
    print(f"New Relic collector TLS connection returned HTTP {error.code}.")
try:
    opener.open("https://example.com/", timeout=5)
except OSError as error:
    if "403 Forbidden" not in str(error):
        raise
    print("The egress proxy denies unrelated destinations.")
else:
    raise SystemExit("The egress proxy allowed an unrelated destination.")
PY
trap - EXIT
if docker inspect --format '{{.State.Running}}' "$old_proxy" 2>/dev/null | grep -qx true; then
  docker stop "$old_proxy" >/dev/null
fi
