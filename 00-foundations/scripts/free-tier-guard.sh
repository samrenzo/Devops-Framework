#!/usr/bin/env bash
#
# free-tier-guard.sh — quick scan for AWS resources likely to cost money.
# Run this at the END of every session working in AWS.
#
# Requires: aws-cli configured (aws configure)
#
set -euo pipefail

REGION="${AWS_REGION:-us-east-1}"
echo "== Free-tier guard: scanning region $REGION =="

echo -e "\n--- Running EC2 instances ---"
aws ec2 describe-instances \
  --region "$REGION" \
  --filters "Name=instance-state-name,Values=running,stopped" \
  --query "Reservations[].Instances[].[InstanceId,InstanceType,State.Name,LaunchTime]" \
  --output table

echo -e "\n--- Unattached EBS volumes (billed even if unattached!) ---"
aws ec2 describe-volumes \
  --region "$REGION" \
  --filters "Name=status,Values=available" \
  --query "Volumes[].[VolumeId,Size,VolumeType,CreateTime]" \
  --output table

echo -e "\n--- Elastic IPs NOT attached to a running instance (billed hourly!) ---"
aws ec2 describe-addresses \
  --region "$REGION" \
  --query "Addresses[?AssociationId==null].[PublicIp,AllocationId]" \
  --output table

echo -e "\n--- NAT Gateways (never free — ~\$0.045/hr each) ---"
aws ec2 describe-nat-gateways \
  --region "$REGION" \
  --filter "Name=state,Values=available" \
  --query "NatGateways[].[NatGatewayId,State,CreateTime]" \
  --output table

echo -e "\n--- Load Balancers (ALB/NLB — not free-tier eligible) ---"
aws elbv2 describe-load-balancers \
  --region "$REGION" \
  --query "LoadBalancers[].[LoadBalancerName,Type,State.Code]" \
  --output table 2>/dev/null || echo "(none, or elbv2 not applicable)"

echo -e "\n--- RDS instances (free tier: only db.t2/t3/t4g.micro, single-AZ, 750hrs/mo) ---"
aws rds describe-db-instances \
  --region "$REGION" \
  --query "DBInstances[].[DBInstanceIdentifier,DBInstanceClass,MultiAZ,DBInstanceStatus]" \
  --output table 2>/dev/null || echo "(none)"

echo -e "\n== Scan complete. Anything listed above may be costing money. =="
echo "== When in doubt: terraform destroy, or delete manually in console. =="
