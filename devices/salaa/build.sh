#!/usr/bin/env bash
set -euo pipefail
DEVICE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "$DEVICE_DIR/kernel/build.sh" "$@"
