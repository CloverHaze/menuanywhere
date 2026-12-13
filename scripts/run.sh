#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=$(scripts/build_app.sh)
open "$app"
