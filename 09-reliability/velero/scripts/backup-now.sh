#!/usr/bin/env bash
#
# backup-now.sh — takes an immediate, on-demand backup of everything except
# what's excluded (see comments). Resource-level only, per the decision doc.
#
set -euo pipefail

BACKUP_NAME="manual-$(date +%Y%m%d-%H%M%S)"

velero backup create "$BACKUP_NAME" \
  --exclude-namespaces kube-system,kube-node-lease,kube-public \
  --wait

echo ""
velero backup describe "$BACKUP_NAME"
