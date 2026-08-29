#!/usr/bin/env bash
#
# pod-kill-experiment.sh — deletes the running sample-app pod without warning
# and times how long Kubernetes takes to notice and replace it. If the
# observability stack (Phase 7) and alerting (Phase 8) are running, also
# watch for a brief SampleAppTargetDown blip in Prometheus.
#
# This is intentionally simple - a single scripted failure injection, not a
# scheduled/repeatable chaos controller. See decision-reliability-scope.md
# for why (RAM budget).
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

NAMESPACE="dev"

POD=$(kubectl -n "$NAMESPACE" get pods -l app=sample-sample-app -o jsonpath='{.items[0].metadata.name}')
echo "== Target pod: $POD =="

echo "== Recording pod's current start time =="
kubectl -n "$NAMESPACE" get pod "$POD" -o jsonpath='{.status.startTime}'
echo ""

echo "== Killing it now =="
DELETE_TIME=$(date +%s)
kubectl -n "$NAMESPACE" delete pod "$POD"

echo "== Watching for a replacement to become Ready =="
kubectl -n "$NAMESPACE" wait --for=condition=Ready pod -l app=sample-sample-app --timeout=120s
RECOVER_TIME=$(date +%s)

ELAPSED=$((RECOVER_TIME - DELETE_TIME))
echo ""
echo "== Recovery time: ${ELAPSED}s from deletion to a new pod Ready =="
echo "(Kubernetes' Deployment controller did this automatically - nobody"
echo " ran 'kubectl create' by hand. This is the baseline self-healing"
echo " every Deployment gives you, worth distinguishing from Velero/DR"
echo " above, which is for when the whole NODE is gone, not just a pod.)"

echo ""
echo "If Prometheus/Alertmanager (Phases 7-8) are running, check:"
echo "  http://localhost:9090/alerts  - SampleAppTargetDown may have briefly"
echo "  gone 'pending' during the ${ELAPSED}s gap, likely not long enough to"
echo "  cross its 'for: 2m' threshold - which is itself a useful data point"
echo "  about whether that threshold is well-tuned for real pod restarts."
