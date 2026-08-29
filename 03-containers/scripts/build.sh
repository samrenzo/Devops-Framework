#!/usr/bin/env bash
#
# build.sh — builds the sample app image. Requires a version tag (immutable
# ECR tags mean 'latest' isn't a workable strategy here, which is a good habit
# anyway - always know exactly which build is running where).
#
# Usage: ./build.sh v1
#
set -euo pipefail

TAG="${1:?Usage: ./build.sh <version-tag e.g. v1>}"
IMAGE_NAME="devops-platform/sample-app"

cd "$(dirname "$0")/.."

echo "== Building $IMAGE_NAME:$TAG =="
docker build -t "$IMAGE_NAME:$TAG" -f Dockerfile .

echo ""
echo "Image built. Size breakdown:"
docker images "$IMAGE_NAME:$TAG"

echo ""
echo "Next: ./scripts/scan.sh $TAG   (scan before you push, not after)"
