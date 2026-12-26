#!/usr/bin/env bash
# Runs inside vm-frontend-<env> via `az vm run-command invoke`
# Arguments:
#   $1 = BACKEND_LB_IP (e.g. 4.204.217.87)
#   $2 = FRONTEND_REPO_URL
set -euo pipefail

BACKEND_LB_IP="$1"
FRONTEND_REPO_URL="$2"

export DEBIAN_FRONTEND=noninteractive

# 1. Install Docker & git if missing
if ! command -v docker >/dev/null 2>&1; then
  apt-get update -y
  apt-get install -y docker.io git
  systemctl enable --now docker
else
  command -v git >/dev/null 2>&1 || (apt-get update -y && apt-get install -y git)
fi

# 2. Free port 80 if host nginx is running from cloud-init
if systemctl is-active --quiet nginx 2>/dev/null; then
  systemctl stop nginx
  systemctl disable nginx
fi

mkdir -p /opt/nextops
cd /opt/nextops

# 3. Clone/Update Frontend Repo
if [ -d nextops-dashboard/.git ]; then
  git -C nextops-dashboard pull --ff-only
else
  rm -rf nextops-dashboard
  git clone --depth 1 "$FRONTEND_REPO_URL" nextops-dashboard
fi

cd /opt/nextops/nextops-dashboard

# 4. Write .env so Vite bakes the Backend LB Public IP into the production bundle
cat > .env <<EOF
VITE_API_BASE_URL=http://${BACKEND_LB_IP}:8000
VITE_COPILOT_API_BASE_URL=http://${BACKEND_LB_IP}:8002
EOF

# 5. Build multi-stage Docker image (Node build -> Nginx serve) & run on port 80
docker build -t nextops-dashboard:latest .

docker rm -f nextops-dashboard || true
docker run -d \
  --name nextops-dashboard \
  --restart unless-stopped \
  -p 80:80 \
  nextops-dashboard:latest

# Local smoke check
sleep 2
curl -fsS -I http://127.0.0.1:80/ | head -5
echo "Frontend Docker container deployed successfully."
