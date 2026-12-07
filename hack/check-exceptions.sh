#!/usr/bin/env bash
# Security exceptions are allowed, but never open-ended. Each accepted
# finding needs an owner, a reason and an expiry at most 90 days ahead,
# and an expired one fails the build until it is fixed or re-approved.
# Also applies to IGNORE lines in the ZAP rule policy (review date).
#
# usage: hack/check-exceptions.sh [exceptions.json]   (default: security/exceptions.json)
#        hack/check-exceptions.sh --self-test
set -euo pipefail
cd "$(dirname "$0")/.."

today=$(date -u +%F)
max=$(date -u -d '+90 days' +%F 2>/dev/null || date -u -v+90d +%F)

check_json() {
  local file=$1
  jq -r --arg today "$today" --arg max "$max" '
    .exceptions[] |
    (.expires | sub("^TODAY\\+30$"; ($today | strptime("%Y-%m-%d") | mktime + 30*86400 | strftime("%Y-%m-%d")))) as $exp |
    if ((.owner // "") == "" or (.reason // "") == "") then "\(.id): owner and reason are required"
    elif $exp < $today then "\(.id): expired on \($exp)"
    elif $exp > $max then "\(.id): expiry \($exp) is more than 90 days out"
    else empty end' "$file"
}

check_zap() {
  local line date
  while IFS= read -r line; do
    date=$(grep -oE 'review [0-9]{4}-[0-9]{2}-[0-9]{2}' <<<"$line" | cut -d' ' -f2 || true)
    if [[ -z $date ]]; then
      echo "ZAP $(cut -f1 <<<"$line"): IGNORE needs 'review YYYY-MM-DD'"
    elif [[ $date < $today ]]; then
      echo "ZAP $(cut -f1 <<<"$line"): review date $date has passed"
    fi
  done < <(awk -F'\t' '$1 ~ /^[0-9]+$/ && $2 == "IGNORE"' .zap/rules.tsv)
}

if [[ ${1:-} == --self-test ]]; then
  [[ -n $(check_json test/exceptions/expired.json) ]] || { echo "expired entry not caught"; exit 1; }
  [[ -n $(check_json test/exceptions/no-owner.json) ]] || { echo "missing owner not caught"; exit 1; }
  [[ -z $(check_json test/exceptions/valid.json) ]] || { echo "valid entry rejected"; exit 1; }
  echo "check-exceptions self-test: ok"
  exit 0
fi

problems=$( { check_json "${1:-security/exceptions.json}"; check_zap; } )
if [[ -n $problems ]]; then
  echo "$problems"
  exit 1
fi
echo "exceptions: ok"
