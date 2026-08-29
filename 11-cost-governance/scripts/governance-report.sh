#!/usr/bin/env bash
#
# governance-report.sh — pulls real AWS billing data (Cost Explorer), a
# free-tier resource scan (Phase 1's guard script), and Kyverno policy
# compliance data (Phase 6) into one markdown report. This is the
# "governance dashboard" for this project - deliberately a generated
# document rather than another always-on service competing for RAM.
#
set -euo pipefail

OUT_DIR="$(dirname "$0")/../reports"
mkdir -p "$OUT_DIR"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
REPORT="$OUT_DIR/governance-report-${TIMESTAMP}.md"

START_DATE=$(date -u -d "30 days ago" +%Y-%m-%d 2>/dev/null || date -u -v-30d +%Y-%m-%d)
END_DATE=$(date -u +%Y-%m-%d)

echo "# Governance Report — $(date -u +%Y-%m-%d\ %H:%M\ UTC)" > "$REPORT"
echo "" >> "$REPORT"

echo "## Cost — last 30 days by service (AWS Cost Explorer)" >> "$REPORT"
echo '```' >> "$REPORT"
aws ce get-cost-and-usage \
  --time-period Start="$START_DATE",End="$END_DATE" \
  --granularity MONTHLY \
  --metrics "UnblendedCost" \
  --group-by Type=DIMENSION,Key=SERVICE \
  --query "ResultsByTime[0].Groups[?Metrics.UnblendedCost.Amount!='0'].[Keys[0],Metrics.UnblendedCost.Amount]" \
  --output table >> "$REPORT" 2>&1 || echo "(Cost Explorer data not yet available - it can take 24h after account activity to populate)" >> "$REPORT"
echo '```' >> "$REPORT"
echo "" >> "$REPORT"

echo "## Free-tier resource scan" >> "$REPORT"
echo '```' >> "$REPORT"
"$(dirname "$0")/../../00-foundations/scripts/free-tier-guard.sh" >> "$REPORT" 2>&1 || true
echo '```' >> "$REPORT"
echo "" >> "$REPORT"

echo "## Policy compliance (Kyverno PolicyReports)" >> "$REPORT"
if command -v kubectl >/dev/null 2>&1 && kubectl get policyreport -A >/dev/null 2>&1; then
  echo '```' >> "$REPORT"
  kubectl get policyreport -A -o custom-columns=\
"NAMESPACE:.metadata.namespace,POLICY:.results[*].policy,RESULT:.results[*].result" >> "$REPORT" 2>&1
  echo '```' >> "$REPORT"
else
  echo "(kubectl not configured or Kyverno not installed - skipped)" >> "$REPORT"
fi
echo "" >> "$REPORT"

echo "## CloudTrail — recent IAM/EC2 changes (last 20 events)" >> "$REPORT"
echo '```' >> "$REPORT"
aws cloudtrail lookup-events \
  --max-results 20 \
  --query "Events[].[EventTime,Username,EventName]" \
  --output table >> "$REPORT" 2>&1 || echo "(CloudTrail not yet enabled - run terraform apply in this phase first)" >> "$REPORT"
echo '```' >> "$REPORT"

echo ""
echo "Report written to: $REPORT"
