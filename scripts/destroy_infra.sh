#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${ROOT_DIR}/infra"
TFVARS_FILE="${TF_DIR}/envs/dev.tfvars"

if [[ ! -f "${TFVARS_FILE}" ]]; then
  echo "Missing ${TFVARS_FILE}. Copy infra/envs/dev.tfvars.example and fill values."
  exit 1
fi

echo "Destroying all Terraform-managed AWS assets..."
echo "Terraform directory: ${TF_DIR}"
echo "Vars file: ${TFVARS_FILE}"

terraform -chdir="${TF_DIR}" init -input=false >/dev/null
terraform -chdir="${TF_DIR}" destroy -var-file="envs/dev.tfvars" -auto-approve
