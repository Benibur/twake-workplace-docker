#!/bin/bash
# compose-wrapper.sh — OnlyOffice Document Server
# Minimal wrapper for consistency with other services.
# OnlyOffice has no config templates to process.
set -e

ACTION="$1"

# Load environment variables
set -a
source ../.env
set +a

# Pass all arguments to docker compose
sudo docker compose --env-file ../.env "$@"
