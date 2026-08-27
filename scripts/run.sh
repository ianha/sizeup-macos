#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

./scripts/build_app.sh

echo "🚀 Launching SizeUp.app..."
open build/SizeUp.app
