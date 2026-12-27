#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[[ "$SCRIPT_DIR" != "${BASH_SOURCE[0]}" ]] || SCRIPT_DIR=.
cd "$SCRIPT_DIR"
PROJECT_DIR="$(pwd -P)"
PORT="${PORT:-3000}"
OUTPUT_DIR="$PROJECT_DIR/dist"
DEPLOYMENT_DIR="/home/runner/work/_temp/omgithub-web"
DEPLOYMENT_FILE="$DEPLOYMENT_DIR/deployment-output.json"

run_timed() {
  /usr/bin/time -p "$@"
}

[[ "$PORT" =~ ^[0-9]+$ ]] && (( PORT > 0 && PORT < 65536 )) || {
  echo "PORT must be a valid TCP port; got '$PORT'." >&2
  exit 1
}

if [[ -f "$PROJECT_DIR/package.json" ]]; then
  if [[ -f "$PROJECT_DIR/package-lock.json" ]]; then
    run_timed npm ci --no-audit --no-fund
  else
    run_timed npm install --no-audit --no-fund
  fi
  if run_timed node -e "const p=require('./package.json'); process.exit(p.scripts?.build ? 0 : 1)"; then
    run_timed npm run build
  fi
  [[ -f "$OUTPUT_DIR/index.html" ]] || {
    echo "Build did not create $OUTPUT_DIR/index.html." >&2
    exit 1
  }
elif [[ -f "$PROJECT_DIR/index.html" ]]; then
  run_timed mkdir -p "$OUTPUT_DIR"
  run_timed cp "$PROJECT_DIR/index.html" "$OUTPUT_DIR/index.html"
else
  # Keep a meaningful, non-empty static build available in an empty starter repo.
  run_timed mkdir -p "$OUTPUT_DIR"
  run_timed tee "$OUTPUT_DIR/index.html" >/dev/null <<'HTML'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="theme-color" content="#101a27">
  <title>PlayGround · Preview ready</title>
  <style>
    :root { color-scheme: dark; font-family: Inter, ui-sans-serif, system-ui, sans-serif; background: #101a27; color: #f3f5f8; }
    * { box-sizing: border-box; }
    body { min-height: 100vh; margin: 0; display: grid; place-items: center; padding: 24px; background: radial-gradient(ellipse at 50% 0%, #264454 0, #101a27 58%); }
    main { width: min(680px, 100%); padding: clamp(26px, 6vw, 52px); border: 1px solid #ffffff20; border-radius: 24px; background: #142331e8; box-shadow: 0 24px 80px #0006; }
    .badge { display: inline-flex; gap: 8px; align-items: center; color: #9fe2c5; font-size: 12px; font-weight: 750; letter-spacing: .12em; text-transform: uppercase; }
    .dot { width: 8px; height: 8px; border-radius: 50%; background: #64dfa7; box-shadow: 0 0 16px #64dfa7; }
    h1 { margin: 24px 0 12px; font-size: clamp(32px, 7vw, 54px); line-height: 1.02; letter-spacing: -.045em; }
    p { max-width: 48ch; color: #b7c4d0; font-size: 16px; line-height: 1.7; }
    .card { margin-top: 28px; padding: 18px 20px; border-radius: 14px; background: #0c1722; color: #cbd6df; font-size: 14px; line-height: 1.6; }
    .card strong { color: #fff; }
  </style>
</head>
<body>
  <main>
    <div class="badge"><span class="dot"></span> Preview server online</div>
    <h1>PlayGround is ready.</h1>
    <p>The static preview is being served successfully. Add an <code>index.html</code> or a package project with a build script to replace this starter screen.</p>
    <div class="card"><strong>Build output</strong><br>dist/index.html · served from this project</div>
  </main>
</body>
</html>
HTML
fi

run_timed mkdir -p "$DEPLOYMENT_DIR"
run_timed node -e 'const fs=require("node:fs"); const path=require("node:path"); fs.writeFileSync(process.argv[1], JSON.stringify({project:path.resolve(process.argv[2]),directory:path.resolve(process.argv[3])})+"\n")' "$DEPLOYMENT_FILE" "$PROJECT_DIR" "$OUTPUT_DIR"

echo "Serving $OUTPUT_DIR on 0.0.0.0:$PORT"
run_timed python3 -m http.server "$PORT" --bind 0.0.0.0 --directory "$OUTPUT_DIR"
