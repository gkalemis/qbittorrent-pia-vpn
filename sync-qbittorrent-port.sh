#!/bin/sh
set -eu

api_url="http://127.0.0.1:${QBITTORRENT_WEBUI_PORT:-8081}/api/v2"
referer="http://127.0.0.1:${QBITTORRENT_WEBUI_PORT:-8081}"
port_file=/gluetun/forwarded_port
cookie_file=/tmp/qbittorrent-cookie
heartbeat_file=/tmp/port-forward-healthy
last_port=

while true; do
  if [ -r "$port_file" ]; then
    port="$(tr -cd '0-9' < "$port_file")"

    if [ -n "$port" ]; then
      login_status="$(curl --silent --show-error \
        --cookie-jar "$cookie_file" \
        --referer "$referer" \
        --data-urlencode "username=$QBITTORRENT_USER" \
        --data-urlencode "password=$QBITTORRENT_PASS" \
        --output /dev/null \
        --write-out '%{http_code}' \
        "$api_url/auth/login" || true)"

      if { [ "$login_status" = 200 ] || [ "$login_status" = 204 ]; } && \
        curl --fail --silent --show-error \
        --cookie "$cookie_file" \
        --referer "$referer" \
        --data-urlencode "json={\"listen_port\":$port,\"upnp\":false,\"random_port\":false}" \
        "$api_url/app/setPreferences" >/dev/null; then
        touch "$heartbeat_file"

        if [ "$port" != "$last_port" ]; then
          curl --fail --silent --show-error \
            --cookie "$cookie_file" \
            --referer "$referer" \
            --data 'hashes=all' \
            "$api_url/torrents/reannounce" >/dev/null || true
          echo "qBittorrent peer port updated to $port"
        fi

        last_port="$port"
      fi
    fi
  fi

  sleep 30
done
