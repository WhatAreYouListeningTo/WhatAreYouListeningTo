#!/usr/bin/env bash
# First-time setup for the WhatAreYouListeningTo station (AzuraCast).
# Safe to re-run: it never overwrites existing env files.
set -euo pipefail
cd "$(dirname "$0")"

command -v docker >/dev/null || { echo "Docker is not installed."; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "Docker Compose v2 is required."; exit 1; }

if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "Created .env"
fi

if [[ ! -f azuracast.env ]]; then
  cp azuracast.env.example azuracast.env
  # Replace the sample database password with a random one.
  pw="$(openssl rand -hex 24)"
  sed -i "s/^MYSQL_PASSWORD=.*/MYSQL_PASSWORD=${pw}/" azuracast.env
  chmod 600 azuracast.env
  echo "Created azuracast.env with a random MySQL password"
fi

docker compose config --quiet
docker compose pull
docker compose up -d

echo
echo "AzuraCast is starting. Open http://<this-server>/ to create the admin account."
