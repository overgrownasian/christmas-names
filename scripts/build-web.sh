#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot_bin="${GODOT_BIN:-godot}"
mkdir -p dist
"$godot_bin" --headless --editor --import
"$godot_bin" --headless --export-release Web dist/index.html
cp share.js roster.js dist/
touch dist/.nojekyll
