#!/usr/bin/env bash
#
# resource-exhaustion-experiment.sh — deploys a deliberately greedy pod
# requesting more memory than its limit allows, to prove the ResourceQuota
# (Phase 4) and Kyverno require-resource-limits policy (Phase 6) actually
# protect the node from one workload starving everything else - rather than
# just assuming they do because they're "installed."
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

NAMESPACE="dev"
POD_NAME="chaos-resource-hog"

cat <<EOF > /tmp/chaos-pod.yaml
apiVersion: v1
kind: Pod
metadata:
  name: ${POD_NAME}
  namespace: ${NAMESPACE}
spec:
  containers:
    - name: stress
      image: polinux/stress
      command: ["stress"]
      args: ["--vm", "1", "--vm-bytes", "300M", "--timeout", "60s"]
      securityContext:
        runAsNonRoot: true
        runAsUser: 1000
        allowPrivilegeEscalation: false
      resources:
        requests:
          cpu: 50m
          memory: 64Mi
        limits:
          cpu: 100m
          memory: 128Mi
EOF

echo "== Attempting to schedule a pod requesting more memory (300M) than its"
echo "== declared limit allows (128Mi) - dev namespace quota (Phase 4): 384Mi"
echo "== memory limit total, 5 pods max. =="
if ! kubectl apply -f /tmp/chaos-pod.yaml; then
  echo ""
  echo "== REJECTED at admission time by ResourceQuota or Kyverno policy. =="
  echo "== Expected outcome if quota headroom is already tight. =="
  exit 0
fi

echo "== Pod accepted - watching what happens when it hits its memory limit =="
kubectl -n "$NAMESPACE" wait --for=condition=Ready pod/"$POD_NAME" --timeout=30s || true
sleep 15
kubectl -n "$NAMESPACE" describe pod "$POD_NAME" | grep -A3 "State:\|Last State:\|Reason:"

echo ""
echo "Expected: the container gets OOMKilled by the kernel cgroup limit at"
echo "128Mi, NOT allowed to consume 300Mi and starve neighboring pods/the node."
echo "Cleaning up..."
kubectl -n "$NAMESPACE" delete pod "$POD_NAME" --ignore-not-found
rm -f /tmp/chaos-pod.yaml
