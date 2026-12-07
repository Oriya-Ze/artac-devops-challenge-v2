#!/usr/bin/env bash
set -euo pipefail

: "${IMAGE_REPO:?IMAGE_REPO must be set}"
: "${TAG_PARAM:?TAG_PARAM must be set}"
: "${LOG_GROUP:?LOG_GROUP must be set}"
: "${AWS_REGION:?AWS_REGION must be set}"
NAME=sentiment-api
PORT=8080

wait_ready() {
  for _ in $(seq 1 30); do
    curl -fsS "http://localhost:${PORT}/ready" >/dev/null 2>&1 && return 0
    sleep 2
  done
  return 1
}

TOKEN=$(curl -fsS -X PUT http://169.254.169.254/latest/api/token -H 'X-aws-ec2-metadata-token-ttl-seconds: 300')
INSTANCE_ID=$(curl -fsS -H "X-aws-ec2-metadata-token: ${TOKEN}" http://169.254.169.254/latest/meta-data/instance-id)

TAG=$(aws ssm get-parameter --region "${AWS_REGION}" --name "${TAG_PARAM}" --query Parameter.Value --output text)
IMAGE="${IMAGE_REPO}:${TAG}"
echo "=== Deploying ${IMAGE} on ${INSTANCE_ID} ==="

echo "=== Pulling ==="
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
docker run -d \
  --name "${NAME}" \
  --restart unless-stopped \
  -p "${PORT}:${PORT}" \
  -e FORWARDED_ALLOW_IPS='*' \
  --log-driver awslogs \
  --log-opt awslogs-region="${AWS_REGION}" \
  --log-opt awslogs-group="${LOG_GROUP}" \
  --log-opt awslogs-stream="${INSTANCE_ID}" \
  --log-opt mode=non-blocking \
  "${IMAGE}"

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
