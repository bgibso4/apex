#!/bin/sh
# Runs a command with the health Worker's API key in EXPO_PUBLIC_HEALTH_WORKER_KEY,
# read from the Mac login Keychain, so the key never lives in source.
# Expo inlines EXPO_PUBLIC_* into the JS bundle at build time.
# Usage: scripts/with-worker-key.sh <command> [args...]
set -eu

SERVICE=apex-health-worker-key
ACCOUNT=apex

if ! key=$(security find-generic-password -s "$SERVICE" -a "$ACCOUNT" -w 2>/dev/null) || [ -z "$key" ]; then
  echo "error: no health Worker key in the login Keychain (service '$SERVICE', account '$ACCOUNT')." >&2
  echo "Add it with: security add-generic-password -s $SERVICE -a $ACCOUNT -w" >&2
  exit 1
fi

EXPO_PUBLIC_HEALTH_WORKER_KEY=$key
export EXPO_PUBLIC_HEALTH_WORKER_KEY
exec "$@"
