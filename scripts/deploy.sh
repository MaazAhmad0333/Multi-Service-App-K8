#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="/opt/shoplite"
IMAGE_TAG="${IMAGE_TAG:?Set IMAGE_TAG to the commit SHA to deploy.}"
APP_DOMAIN="${APP_DOMAIN:?Set APP_DOMAIN to the production hostname.}"
AWS_REGION="${AWS_REGION:-ap-south-1}"

if [[ ! "$APP_DOMAIN" =~ ^[A-Za-z0-9.-]+$ ]]; then
  echo "ERROR: APP_DOMAIN must be a hostname without a scheme or path."
  exit 1
fi

if [[ ! -f "$ROOT/.env" ]]; then
  echo "ERROR: $ROOT/.env is missing. Configure it on the VM using .env.example as a template."
  exit 1
fi

if ! command -v aws >/dev/null 2>&1; then
  echo "ERROR: AWS CLI is required on the VM to authenticate to ECR."
  exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
  echo "ERROR: Docker is required on the VM."
  exit 1
fi

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

aws ecr get-login-password --region "$AWS_REGION" |
  docker login --username AWS --password-stdin "$REGISTRY"

for service in frontend catalog inventory orders; do
  image="${REGISTRY}/shoplite/${service}:${IMAGE_TAG}"
  docker pull "$image"
  docker tag "$image" "shop-${service}:${IMAGE_TAG}"
done

cd "$ROOT"
SERVER_NAME="$APP_DOMAIN" FRONTEND_BIND="127.0.0.1:8080:80" TAG="$IMAGE_TAG" "$ROOT/scripts/up.sh"
