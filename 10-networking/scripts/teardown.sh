#!/usr/bin/env bash
#
# teardown.sh — uninstalls ingress-nginx and cert-manager independently
# (useful for RAM management alongside other phases), and optionally
# reverts the Security Group rules via terraform destroy.
#
set -euo pipefail
: "${KUBECONFIG:?Set KUBECONFIG first}"

read -p "Uninstall ingress-nginx? (y/N) " a
[[ "$a" == "y" || "$a" == "Y" ]] && { helm uninstall ingress-nginx -n ingress-nginx; kubectl delete namespace ingress-nginx --ignore-not-found; }

read -p "Uninstall cert-manager? (y/N) " b
[[ "$b" == "y" || "$b" == "Y" ]] && { helm uninstall cert-manager -n cert-manager; kubectl delete namespace cert-manager --ignore-not-found; }

read -p "Revert the Security Group 80/443 rules via terraform destroy? (y/N) " c
if [[ "$c" == "y" || "$c" == "Y" ]]; then
  cd "$(dirname "$0")/../terraform"
  terraform destroy -auto-approve
fi

echo "Done."
