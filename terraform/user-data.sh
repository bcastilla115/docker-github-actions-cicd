#!/usr/bin/env bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
# Do not enable xtrace: the host generates a database credential below.
apt-get update
apt-get install -y ca-certificates curl openssl util-linux python3
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
. /etc/os-release
printf 'deb [arch=%s signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu %s stable\n' "$(dpkg --print-architecture)" "$VERSION_CODENAME" > /etc/apt/sources.list.d/docker.list
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker
if systemctl cat snap.amazon-ssm-agent.amazon-ssm-agent.service >/dev/null 2>&1; then
  systemctl start snap.amazon-ssm-agent.amazon-ssm-agent.service
elif systemctl cat amazon-ssm-agent.service >/dev/null 2>&1; then
  systemctl enable --now amazon-ssm-agent
else
  apt-get install -y snapd
  snap install amazon-ssm-agent --classic
  snap start amazon-ssm-agent
fi
# Docker log rotation is a simple disk-space safeguard.
install -d -m 0755 /etc/docker
printf '%s\n' '{"log-driver":"json-file","log-opts":{"max-size":"10m","max-file":"3"}}' > /etc/docker/daemon.json
systemctl restart docker
install -d -m 0700 /opt/it-inventory /opt/it-inventory/scripts /opt/it-inventory/state
install -d -m 0755 /opt/it-inventory/db
cd /opt/it-inventory
printf '%s' '${compose_b64}' | base64 -d > compose.staging.yaml
printf '%s' '${seed_b64}' | base64 -d > db/init.sql
printf '%s' '${common_b64}' | base64 -d > scripts/common.sh
printf '%s' '${deploy_b64}' | base64 -d > scripts/deploy.sh
printf '%s' '${rollback_b64}' | base64 -d > scripts/rollback.sh
printf '%s' '${smoke_b64}' | base64 -d > scripts/smoke-test.sh
chmod 700 scripts/*.sh
chmod 644 db/init.sql
printf '%s\n' '${image_repo}' > image-repository
if [[ ! -e .env ]]; then
  umask 077
  {
    printf '%s\n' 'POSTGRES_DB=it_inventory' 'POSTGRES_USER=inventory_app' 'POSTGRES_IMAGE=${postgres_image}'
    printf 'POSTGRES_PASSWORD=%s\n' "$(openssl rand -hex 32)"
  } > .env
fi
chmod 600 .env
docker compose version
touch /opt/it-inventory/bootstrap-ready
