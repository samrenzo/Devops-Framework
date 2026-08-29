#!/usr/bin/env bash
#
# budget-alarm.sh — creates an AWS Budget that emails you if spend crosses
# a threshold. For a free-tier project, set this LOW ($1) so any accidental
# billable resource (NAT gateway, EIP, wrong instance type) pages you fast.
#
# Usage:
#   EMAIL="you@example.com" ./budget-alarm.sh
#
set -euo pipefail

: "${EMAIL:?Set EMAIL env var, e.g. EMAIL=you@example.com ./budget-alarm.sh}"
BUDGET_AMOUNT="${BUDGET_AMOUNT:-1}"   # USD, deliberately low for free-tier
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

echo "== Creating \$$BUDGET_AMOUNT/month budget alarm for account $ACCOUNT_ID =="

cat > /tmp/budget.json <<EOF
{
  "BudgetName": "devops-platform-free-tier-guard",
  "BudgetLimit": {
    "Amount": "$BUDGET_AMOUNT",
    "Unit": "USD"
  },
  "TimeUnit": "MONTHLY",
  "BudgetType": "COST"
}
EOF

cat > /tmp/notifications.json <<EOF
[
  {
    "Notification": {
      "NotificationType": "ACTUAL",
      "ComparisonOperator": "GREATER_THAN",
      "Threshold": 80,
      "ThresholdType": "PERCENTAGE"
    },
    "Subscribers": [
      { "SubscriptionType": "EMAIL", "Address": "$EMAIL" }
    ]
  },
  {
    "Notification": {
      "NotificationType": "FORECASTED",
      "ComparisonOperator": "GREATER_THAN",
      "Threshold": 100,
      "ThresholdType": "PERCENTAGE"
    },
    "Subscribers": [
      { "SubscriptionType": "EMAIL", "Address": "$EMAIL" }
    ]
  }
]
EOF

aws budgets create-budget \
  --account-id "$ACCOUNT_ID" \
  --budget "file:///tmp/budget.json" \
  --notifications-with-subscribers "file:///tmp/notifications.json" \
  && echo "Budget alarm created: alerts at 80% actual and 100% forecasted of \$$BUDGET_AMOUNT."

rm -f /tmp/budget.json /tmp/notifications.json

echo "Confirm the email subscription — AWS Budgets sends a confirmation email to $EMAIL for some notification types."
