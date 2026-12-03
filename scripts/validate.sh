#!/usr/bin/env bash
# Validate all kustomizations: build every overlay to catch YAML mistakes before Argo CD does.
# Usage: ./scripts/validate.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
EXIT_CODE=0

for d in manifests/hello/overlays/dev manifests/hello/overlays/prod; do
  echo "== $d"
  if kustomize build "$REPO_ROOT/$d" >/dev/null 2>&1; then
    echo "ok"
  else
    EXIT_CODE=1
  fi
done

exit "$EXIT_CODE"
