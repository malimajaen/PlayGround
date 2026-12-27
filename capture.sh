#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[[ "$SCRIPT_DIR" != "${BASH_SOURCE[0]}" ]] || SCRIPT_DIR=.
cd "$SCRIPT_DIR"
PROJECT_DIR="$(pwd -P)"
RUNTIME_DIR="${RUNTIME_DIR:-/home/runner/work/_temp/omgithub-runtime}"

run_timed() {
  /usr/bin/time -p "$@"
}

: "${CAPTURE_URL:?Set CAPTURE_URL to the exact preview URL to capture.}"
: "${CAPTURE_DIR:?Set CAPTURE_DIR to the evidence directory.}"
[[ "$CAPTURE_URL" == http://* || "$CAPTURE_URL" == https://* ]] || {
  echo "CAPTURE_URL must be an absolute http(s) URL." >&2
  exit 1
}

run_timed mkdir -p "$CAPTURE_DIR"
run_timed node "$RUNTIME_DIR/scripts/default-capture.mjs"

for view in desktop mobile; do
  image="$CAPTURE_DIR/final-$view.png"
  [[ -s "$image" ]] || { echo "Missing or empty capture: $image" >&2; exit 1; }
  run_timed file "$image"
done
