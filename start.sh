#!/bin/bash
set -euo pipefail

DATA_DIR="/app/data"
HOME_DIR="${DATA_DIR}/home"
WORK_DIR="${DATA_DIR}/workspace"
SECRETS_DIR="${DATA_DIR}/.secrets"
TOKEN_FILE="${SECRETS_DIR}/operator-token"
NGINX_RUN="/run/nginx"
GATEWAY_PORT=8080

mkdir -p \
  "${HOME_DIR}" \
  "${WORK_DIR}" \
  "${SECRETS_DIR}" \
  "/tmp/cache" \
  "${NGINX_RUN}/client_body" \
  "${NGINX_RUN}/proxy" \
  "${NGINX_RUN}/fastcgi" \
  "${NGINX_RUN}/uwsgi" \
  "${NGINX_RUN}/scgi"

chmod 0700 "${SECRETS_DIR}"

# Generate a persistent 32-byte hex operator token on first start
if [[ ! -s "${TOKEN_FILE}" ]]; then
  openssl rand -hex 32 > "${TOKEN_FILE}"
  chmod 0600 "${TOKEN_FILE}"
fi
OPERATOR_TOKEN="$(tr -d '[:space:]' < "${TOKEN_FILE}")"

# Repair ownership on every boot (handles Cloudron backup restores cleanly)
chown -R cloudron:cloudron "${DATA_DIR}" "/tmp/cache" "${NGINX_RUN}"

# Source optional user environment overrides (e.g. provider keys or proxy settings)
if [[ -f "${DATA_DIR}/env.sh" ]]; then
  # shellcheck disable=SC1091
  source "${DATA_DIR}/env.sh"
fi

export HOME="${HOME_DIR}"
export NODECODE_HOME="${HOME_DIR}"
export XDG_CACHE_HOME="/tmp/cache"
export NODECODE_GATEWAY_PORT="${GATEWAY_PORT}"
export NODECODE_GATEWAY_OPERATOR_TOKEN="${OPERATOR_TOKEN}"

# Ensure the bundled MIT nodecode-web cell is enabled in NODECODE_HOME
if [[ ! -e "${HOME_DIR}/cells/nodecode-web" ]]; then
  gosu cloudron:cloudron /app/code/nodecode/nodecode add nc://web --yes
fi

# Generate runtime nginx config in ephemeral /run tmpfs
cat <<NGINX > "${NGINX_RUN}/nginx.conf"
worker_processes 1;
pid ${NGINX_RUN}/nginx.pid;
error_log stderr warn;

events {
    worker_connections 512;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;
    access_log off;
    sendfile on;
    tcp_nodelay on;
    keepalive_timeout 65;

    client_body_temp_path ${NGINX_RUN}/client_body;
    proxy_temp_path       ${NGINX_RUN}/proxy;
    fastcgi_temp_path     ${NGINX_RUN}/fastcgi;
    uwsgi_temp_path       ${NGINX_RUN}/uwsgi;
    scgi_temp_path        ${NGINX_RUN}/scgi;

    map \$http_upgrade \$connection_upgrade {
        default upgrade;
        ''      close;
    }

    server {
        listen 8000;
        listen [::]:8000;
        server_name _;
        absolute_redirect off;

        client_max_body_size 50m;

        # Unauthenticated liveness probe for Cloudron health checks
        location = /healthz {
            proxy_pass http://127.0.0.1:${GATEWAY_PORT}/healthz;
            proxy_http_version 1.1;
            proxy_set_header Host 127.0.0.1:${GATEWAY_PORT};
        }

        # Cloudron proxyAuth SSO protects / and /web; redirect into authenticated web session
        location = / {
            add_header Cache-Control "no-store" always;
            return 302 /web/#t=${OPERATOR_TOKEN};
        }

        location = /web {
            add_header Cache-Control "no-store" always;
            return 302 /web/#t=${OPERATOR_TOKEN};
        }

        location /web/ {
            proxy_pass http://127.0.0.1:${GATEWAY_PORT}/web/;
            proxy_http_version 1.1;
            proxy_set_header Host 127.0.0.1:${GATEWAY_PORT};
            proxy_buffering off;
        }

        location /api/ {
            proxy_pass http://127.0.0.1:${GATEWAY_PORT}/api/;
            proxy_http_version 1.1;
            proxy_set_header Host 127.0.0.1:${GATEWAY_PORT};
            proxy_buffering off;
            proxy_read_timeout 3600s;
            proxy_send_timeout 3600s;
        }

        location = /gateway {
            proxy_pass http://127.0.0.1:${GATEWAY_PORT}/gateway;
            proxy_http_version 1.1;
            proxy_set_header Host 127.0.0.1:${GATEWAY_PORT};
            proxy_set_header Origin http://127.0.0.1:${GATEWAY_PORT};
            proxy_set_header Upgrade \$http_upgrade;
            proxy_set_header Connection \$connection_upgrade;
            proxy_buffering off;
            proxy_read_timeout 86400s;
            proxy_send_timeout 86400s;
        }
    }
}
NGINX
chmod 0600 "${NGINX_RUN}/nginx.conf"
chown cloudron:cloudron "${NGINX_RUN}/nginx.conf"

NGINX_PID=""
NODECODE_PID=""

cleanup() {
  echo "==> Shutting down Nodecode Cloudron container..."
  [[ -n "${NGINX_PID}" ]] && kill -TERM "${NGINX_PID}" 2>/dev/null || true
  [[ -n "${NODECODE_PID}" ]] && kill -TERM "${NODECODE_PID}" 2>/dev/null || true
  wait 2>/dev/null || true
}
trap cleanup SIGTERM SIGINT

echo "==> Starting Nodecode gateway on 127.0.0.1:${GATEWAY_PORT}..."
cd "${WORK_DIR}"
gosu cloudron:cloudron /app/code/nodecode/nodecode gateway run &
NODECODE_PID=$!

# Wait for both /healthz and /web/ to be ready before exposing port 8000
READY=0
for _ in $(seq 1 60); do
  if ! kill -0 "${NODECODE_PID}" 2>/dev/null; then
    echo "==> ERROR: Nodecode gateway exited prematurely." >&2
    exit 1
  fi
  if curl -fsS "http://127.0.0.1:${GATEWAY_PORT}/healthz" >/dev/null 2>&1 \
     && curl -fsS -I "http://127.0.0.1:${GATEWAY_PORT}/web/" >/dev/null 2>&1; then
    READY=1
    break
  fi
  sleep 0.5
done

if [[ "${READY}" -ne 1 ]]; then
  echo "==> ERROR: Timed out waiting for Nodecode gateway and /web/ cell." >&2
  cleanup
  exit 1
fi

echo "==> Nodecode gateway + web UI ready; starting nginx reverse proxy on :8000..."
gosu cloudron:cloudron /usr/sbin/nginx -e stderr -c "${NGINX_RUN}/nginx.conf" -g "daemon off;" &
NGINX_PID=$!

# Exit if either child exits so Cloudron health/restart handles recovery
wait -n "${NODECODE_PID}" "${NGINX_PID}"
EXIT_CODE=$?
cleanup
exit "${EXIT_CODE}"
