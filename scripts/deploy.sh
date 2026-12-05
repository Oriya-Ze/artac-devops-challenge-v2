#!/usr/bin/env bash
# Runs on the EC2 instance (via SSM AWS-RunShellScript). Deploys IMAGE and
# rolls back to the previous container if the new one does not become ready.
set -euo pipefail

: "${IMAGE:?IMAGE must be set}"
NAME=sentiment-api
PORT=8080

wait_ready() {
  for _ in $(seq 1 30); do
    curl -fsS "http://localhost:${PORT}/ready" >/dev/null 2>&1 && return 0
    sleep 2
  done
  return 1
}

echo "=== Pulling ${IMAGE} ==="
docker pull "${IMAGE}"

HAS_PREV=false
if docker inspect "${NAME}" >/dev/null 2>&1; then
  echo "=== Setting aside current container ==="
  docker rm -f "${NAME}-prev" >/dev/null 2>&1 || true
  docker rename "${NAME}" "${NAME}-prev"
  docker stop "${NAME}-prev"
  HAS_PREV=true
fi

echo "=== Starting new container ==="
docker run -d --name "${NAME}" --restart unless-stopped -p "${PORT}:${PORT}" "${IMAGE}"

if wait_ready; then
  if [ "${HAS_PREV}" = true ]; then
    docker rm "${NAME}-prev"
  fi
  docker image prune -f
  echo "=== Deployed ${IMAGE} ==="
  exit 0
fi

echo "=== New container failed readiness check; last logs: ==="
docker logs --tail 100 "${NAME}" 2>&1 || true
docker rm -f "${NAME}"

if [ "${HAS_PREV}" = true ]; then
  echo "=== Rolling back to previous container ==="
  docker rename "${NAME}-prev" "${NAME}"
  docker start "${NAME}"
  if wait_ready; then
    echo "=== Rollback succeeded; previous version is serving ==="
  else
    echo "=== ROLLBACK FAILED: previous container is not ready either ==="
  fi
else
  echo "=== No previous container to roll back to ==="
fi

exit 1
