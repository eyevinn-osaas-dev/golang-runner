#!/usr/bin/env bash
# tests/test-entrypoint-cli-version-pin.sh
#
# The @osaas/cli that the entrypoint runs is installed into the image at the
# version pinned by OSAAS_CLI_VERSION (set once per Dockerfile), never @latest,
# and the entrypoint no longer uses npx.

ENTRYPOINT="scripts/docker-entrypoint.sh"
PASS=0
FAIL=0
pass() { echo "PASS: $1"; PASS=$((PASS + 1)); }
fail() { echo "FAIL: $1"; FAIL=$((FAIL + 1)); }

if grep -rn '@latest' scripts Dockerfile* >/dev/null; then
  fail "@osaas/cli@latest still present"
else
  pass "no @osaas/cli@latest in scripts or Dockerfiles"
fi

for f in Dockerfile Dockerfile.osc; do
  if [ "$(grep -c '^ENV OSAAS_CLI_VERSION=[0-9][0-9.]*$' "$f")" = "1" ]; then
    pass "$f pins OSAAS_CLI_VERSION once"
  else
    fail "$f does not pin OSAAS_CLI_VERSION exactly once"
  fi
done

# Every Dockerfile installs the pinned CLI at build time from that ENV.
for f in Dockerfile*; do
  if grep -q 'npm install --global.*"@osaas/cli@${OSAAS_CLI_VERSION}"' "$f"; then
    pass "$f installs @osaas/cli from OSAAS_CLI_VERSION"
  else
    fail "$f does not install @osaas/cli from OSAAS_CLI_VERSION"
  fi
done

# The entrypoint runs the installed binary by absolute path: no npx, no
# registry call at container start.
if grep -v '^[[:space:]]*#' "$ENTRYPOINT" | grep -q 'npx'; then
  fail "entrypoint still calls npx"
else
  pass "entrypoint has no npx call"
fi
if grep -q 'timeout 60s /usr/local/bin/osc web config-to-env' "$ENTRYPOINT"; then
  pass "entrypoint runs the installed osc by absolute path"
else
  fail "entrypoint does not run /usr/local/bin/osc"
fi

echo "Passed: $PASS Failed: $FAIL"
[ "$FAIL" -eq 0 ]
