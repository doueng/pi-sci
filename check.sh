#!/usr/bin/env bash
# pi-sci's checks: build the SCI bundle, typecheck, lint, run the test suite
# (which drives the installed pi binary and its TUI), then load the checkout
# as a Pi package in a throwaway agent directory and run one program.
# AUDIT=1 also fails on npm audit findings in the pinned test dependencies.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
repo=$PWD
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo '== snabb only (snabb-only: no Python, no bb)'
# snabb-only comes from ~/guix (desktop/bin); elsewhere this step is skipped.
if command -v snabb-only >/dev/null; then snabb-only; else echo 'SKIPPED: no snabb-only on PATH'; fi

echo '== build'
npm ci --ignore-scripts --no-audit --no-fund >/dev/null
./build.bb

echo '== typecheck and lint'
npm run --silent check
npm run --silent lint

echo '== tests'
npm test

echo '== pi loads the package'
# A fresh agent directory, so no personal settings, extensions or skills load.
cat >"$tmp/settings.json" <<EOF
{"packages": ["$repo"], "defaultTools": ["+codemode"],
 "extensions": ["-builtin:codemode"], "codemode": {"mode": "only"}}
EOF
out=$(cd "$tmp" && PI_CODING_AGENT_DIR="$tmp" PI_SCI_TEST_SCRIPTS='["(text (+ 20 22))"]' \
  pi --offline --no-skills --no-prompt-templates --no-context-files --no-session \
    --mode json --print --tools read,bash,edit,write,codemode \
    --provider sci-fixture --model chat --extension "$repo/test/provider.ts" \
    'Run the fixture program.')
if ! grep -qF '"text":"42"' <<<"$out" || ! grep -qF 'Run restricted Clojure with SCI' <<<"$out"; then
  echo "pi did not run SCI through the package:"; tail -c 2000 <<<"$out"; exit 1
fi
echo 'package ok'

echo '== npm audit'
if ! npm audit --audit-level=high; then
  if [[ ${AUDIT:-} == 1 ]]; then exit 1; fi
  echo 'audit findings above are in test-only dependencies; AUDIT=1 makes them fatal'
fi
echo 'all checks passed'
