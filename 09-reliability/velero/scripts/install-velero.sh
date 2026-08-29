#!/usr/bin/env bash
#
# install-velero.sh — installs Velero via its CLI, configured to use the
# node's IAM instance-role credentials (via IMDS) rather than a static
# AWS access key stored as a Kubernetes Secret.
#
# Prereq: velero CLI installed locally (https://velero.io/docs/latest/basic-install/#install-the-cli)
#         KUBECONFIG set, and terraform/ applied (bucket + IAM policy exist).
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

BUCKET="${1:?Usage: ./install-velero.sh <backup-bucket-name> <aws-region>}"
REGION="${2:?Usage: ./install-velero.sh <backup-bucket-name> <aws-region>}"

echo "== Installing Velero (resource backups only - no PV snapshots, see decision doc) =="

velero install \
  --provider aws \
  --plugins velero/velero-plugin-for-aws:v1.10.0 \
  --bucket "$BUCKET" \
  --backup-location-config region="$REGION" \
  --snapshot-location-config region="$REGION" \
  --no-secret \
  --use-node-agent=false \
  --use-volume-snapshots=false \
  --wait

echo ""
echo "== Verify: =="
echo "kubectl -n velero get pods         # should show velero-... Running"
echo "velero backup-location get         # should show 'Available'"
echo ""
echo "NOTE: --no-secret means Velero relies on the node's IAM instance role"
echo "(via IMDS) for S3 access - confirm the pod is scheduled on the k3s node"
echo "and that Phase 4's IMDSv2 hop-limit=2 setting is still in place."
