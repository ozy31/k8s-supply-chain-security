#!/usr/bin/env bash
# DAST: build the app image, run it, and point a ZAP baseline scan at it.
# The baseline scan is passive (spider + inspect responses, no attacks), so
# it is safe for every PR. .zap/rules.tsv decides which findings fail.
set -euo pipefail
cd "$(dirname "$0")/.."
source versions.env

net=dast-$$
cleanup() {
  docker rm -f "$net-app" >/dev/null 2>&1 || true
  docker network rm "$net" >/dev/null 2>&1 || true
}
trap cleanup EXIT

mkdir -p out/dast
chmod 777 out/dast   # ZAP runs as uid 1000 and writes its reports here
cp .zap/rules.tsv out/dast/rules.tsv

docker build -q -t dast-app:local app >/dev/null
docker network create "$net" >/dev/null
docker run -d --name "$net-app" --network "$net" --read-only dast-app:local >/dev/null

for _ in $(seq 1 30); do
  if docker run --rm --network "$net" "$ZAP_IMAGE" \
      curl -fsS "http://$net-app:8080/healthz" >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

# -I: warnings do not fail the run, only rules marked FAIL in rules.tsv.
docker run --rm --network "$net" -v "$PWD/out/dast:/zap/wrk:rw" "$ZAP_IMAGE" \
  zap-baseline.py -t "http://$net-app:8080/version" -c rules.tsv \
    -r report.html -J report.json -I
