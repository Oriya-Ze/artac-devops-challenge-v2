#!/bin/bash
# Boot script for ASG instances (Amazon Linux 2023). Safe to re-run.
# Rendered by Terraform templatefile(): $${...} is a Terraform variable,
# plain $VAR is a shell variable.
set -euo pipefail
exec > >(tee -a /var/log/user-data.log) 2>&1

echo "=== Swap (1 GB) ==="
if [ ! -f /swapfile ]; then
  dd if=/dev/zero of=/swapfile bs=1M count=1024
  chmod 600 /swapfile
  mkswap /swapfile
fi
swapon --show=NAME --noheadings | grep -qx /swapfile || swapon /swapfile
grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab

echo "=== Docker ==="
rpm -q docker >/dev/null 2>&1 || dnf install -y docker
systemctl enable --now docker

echo "=== Instance metadata (IMDSv2) ==="
TOKEN=$(curl -fsS -X PUT http://169.254.169.254/latest/api/token -H 'X-aws-ec2-metadata-token-ttl-seconds: 300')
INSTANCE_ID=$(curl -fsS -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)

echo "=== Image tag from SSM ==="
TAG=$(aws ssm get-parameter --region ${aws_region} --name '${image_tag_parameter}' --query Parameter.Value --output text)
IMAGE="${image_repo}:$TAG"
echo "Image: $IMAGE"

echo "=== Pull ==="
for attempt in 1 2 3 4 5; do
  docker pull "$IMAGE" && break
  [ "$attempt" -eq 5 ] && { echo "Pull failed"; exit 1; }
  sleep 10
done

echo "=== Run ==="
docker rm -f ${container_name} >/dev/null 2>&1 || true
docker run -d \
  --name ${container_name} \
  --restart unless-stopped \
  -p ${app_port}:${app_port} \
  -e FORWARDED_ALLOW_IPS='*' \
  --log-driver awslogs \
  --log-opt awslogs-region=${aws_region} \
  --log-opt awslogs-group=${log_group} \
  --log-opt awslogs-stream="$INSTANCE_ID" \
  --log-opt mode=non-blocking \
  "$IMAGE"

echo "=== User data completed ==="
