#!/usr/bin/env bash
#
# scan.sh — scans the built image with Trivy. Exits non-zero on HIGH/CRITICAL
# findings, so this can be dropped straight into a CI pipeline gate in Phase 5.
#
# Install Trivy first: https://aquasecurity.github.io/trivy/latest/getting-started/installation/
#   (e.g. on Ubuntu/Debian: see docs; on Mac: brew install trivy)
#
# Usage: ./scan.sh v1
#
set -euo pipefail

TAG="${1:?Usage: ./scan.sh <version-tag>}"
IMAGE_NAME="devops-platform/sample-app"

if ! command -v trivy >/dev/null 2>&1; then
  echo "Trivy is not installed. See: https://aquasecurity.github.io/trivy/latest/getting-started/installation/" >&2
  exit 1
fi

echo "== Scanning $IMAGE_NAME:$TAG =="

# --exit-code 1 on HIGH/CRITICAL makes this usable as a CI gate later.
# --ignore-unfixed skips vulns with no available fix yet (nothing actionable
# to do about those right now; revisit policy once real remediation SLAs exist).
trivy image \
  --severity HIGH,CRITICAL \
  --ignore-unfixed \
  --exit-code 1 \
  --format table \
  "$IMAGE_NAME:$TAG"

echo ""
echo "No HIGH/CRITICAL fixable vulnerabilities found. Safe to push."
