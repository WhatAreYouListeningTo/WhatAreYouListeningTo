#!/usr/bin/env bash
# Create (or update) the S3 media bucket and AzuraCast IAM user, then print
# the values to paste into AzuraCast's storage location form.
#
# Usage: ./deploy.sh <bucket-name> [region]
# Example: ./deploy.sh wayl-station-media us-east-2
set -euo pipefail
cd "$(dirname "$0")"

BUCKET="${1:?Usage: ./deploy.sh <bucket-name> [region]}"
REGION="${2:-${AWS_REGION:-us-east-1}}"
STACK="wayl-station-media"

command -v aws >/dev/null || { echo "AWS CLI v2 is required."; exit 1; }

aws cloudformation deploy \
  --region "$REGION" \
  --stack-name "$STACK" \
  --template-file s3-media.yaml \
  --parameter-overrides "BucketName=${BUCKET}" \
  --capabilities CAPABILITY_NAMED_IAM \
  --no-fail-on-empty-changeset

SECRET_ID="$(aws cloudformation describe-stacks --region "$REGION" --stack-name "$STACK" \
  --query "Stacks[0].Outputs[?OutputKey=='CredentialsSecret'].OutputValue" --output text)"

echo
echo "Values for AzuraCast (Administration > Storage Locations > Remote: S3 Compatible):"
aws secretsmanager get-secret-value --region "$REGION" --secret-id "$SECRET_ID" \
  --query SecretString --output text | python3 -c "$(cat <<'PY'
import json, sys
s = json.load(sys.stdin)
print("  Access Key ID: " + s["access_key_id"])
print("  Secret Key:    " + s["secret_access_key"])
print("  Endpoint:      " + s["endpoint"])
print("  Region:        " + s["region"])
print("  Bucket Name:   " + s["bucket"])
print("  API Version:   latest")
PY
)"
echo
echo "Treat the secret key like a password. It stays in Secrets Manager: $SECRET_ID"
