#!/usr/bin/env bash
#
# iam-bootstrap.sh — creates a least-privilege IAM group + user for this project.
# Run this ONCE, authenticated as root or an existing admin, using the AWS CLI.
#
# IMPORTANT: This script deliberately does NOT enable MFA or generate access keys
# programmatically. Those two steps involve secrets/QR codes that should never be
# scripted blind — you'll do them manually in the console (instructions printed
# at the end). This is a deliberate safety choice, not an oversight.
#
set -euo pipefail

GROUP_NAME="devops-platform-group"
USER_NAME="devops-platform-user"
POLICY_NAME="devops-platform-policy"
POLICY_FILE="$(dirname "$0")/../devops-platform-policy.json"

echo "== IAM Bootstrap for devops-platform project =="

# 1. Create the group (idempotent-ish: ignore EntityAlreadyExists)
aws iam create-group --group-name "$GROUP_NAME" 2>/dev/null \
  && echo "Created group: $GROUP_NAME" \
  || echo "Group $GROUP_NAME already exists, continuing."

# 2. Create and attach the scoped policy
POLICY_ARN=$(aws iam list-policies --scope Local --query "Policies[?PolicyName=='$POLICY_NAME'].Arn" --output text)
if [[ -z "$POLICY_ARN" ]]; then
  POLICY_ARN=$(aws iam create-policy \
    --policy-name "$POLICY_NAME" \
    --policy-document "file://$POLICY_FILE" \
    --query "Policy.Arn" --output text)
  echo "Created policy: $POLICY_ARN"
else
  echo "Policy $POLICY_NAME already exists: $POLICY_ARN"
fi

aws iam attach-group-policy --group-name "$GROUP_NAME" --policy-arn "$POLICY_ARN"
echo "Attached policy to group."

# 3. Require MFA for anything beyond self-service (enforced via a policy condition
#    pattern — for a personal free-tier project, simplest robust option is: enable
#    MFA manually, then treat "no MFA = no work" as a personal rule, since a hard
#    Deny-without-MFA policy on a solo account risks self-lockout during setup.)

# 4. Create the IAM user and add to group
aws iam create-user --user-name "$USER_NAME" 2>/dev/null \
  && echo "Created user: $USER_NAME" \
  || echo "User $USER_NAME already exists, continuing."

aws iam add-user-to-group --group-name "$GROUP_NAME" --user-name "$USER_NAME"
echo "Added $USER_NAME to $GROUP_NAME."

cat <<'EOF'

== Bootstrap script done. Manual steps required (do these now in the AWS Console) ==

1. Root account MFA (if not already done):
   Console → top-right account menu → Security credentials → Assign MFA device.
   Use an authenticator app (Google Authenticator / Authy). Store backup codes safely.
   NEVER use the root account for daily work after this.

2. IAM user console password + MFA:
   IAM → Users → devops-platform-user → Security credentials
     → Console access: enable, set password
     → Assign MFA device (same as above)

3. Access keys for CLI/Terraform (only after MFA is set):
   IAM → Users → devops-platform-user → Security credentials → Create access key
     → Choose "Command Line Interface (CLI)"
   Run: aws configure --profile devops-platform
   Paste the Access Key ID / Secret. Set region (e.g. ap-south-1 or us-east-1).

4. From now on, use: aws --profile devops-platform ...
   or: export AWS_PROFILE=devops-platform
   NEVER commit access keys to git. .gitignore already excludes *.env and secrets/.

5. Log out of root. Log back in as devops-platform-user for everything from here on.

EOF
