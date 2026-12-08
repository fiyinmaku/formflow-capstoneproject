#!/usr/bin/env bash
# Usage: ./rollback.sh <image-tag> [actor]
# Sets IMAGE_TAG in .env, pulls that version, restarts, verifies, and logs.
set -euo pipefail
TAG="${1:?usage: rollback.sh <image-tag> [actor]}"
ACTOR="${2:-manual}"
cd /opt/formflow

sed -i "s/^IMAGE_TAG=.*/IMAGE_TAG=${TAG}/" .env
docker compose pull
docker compose up -d

for i in $(seq 1 20); do
  LIVE=$(curl -fs http://localhost/api/version | sed -n 's/.*"version":"\([^"]*\)".*/\1/p' || true)
  if [ "$LIVE" = "$TAG" ]; then
    echo "$(date -u +%FT%TZ) $TAG deploy-or-rollback $ACTOR" >> deploy-history.log
    echo "OK: live version is $LIVE"
    exit 0
  fi
  sleep 3
done
echo "FAILED: expected $TAG but live version is '${LIVE:-none}'" >&2
exit 1
