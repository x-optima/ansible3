#!/usr/bin/env bash
# =============================================================================
# destroy.sh — удаление инфраструктуры проекта
# =============================================================================
#
# Запуск из корня проекта:
#   cd ~/netology/ansible3 && ./destroy.sh
#   ./destroy.sh -y

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="${ROOT_DIR}/terraform"
INVENTORY="${ROOT_DIR}/ansible/prod.yml"

FORCE="${FORCE:-0}"
for arg in "$@"; do
  case "${arg}" in
    -y|--yes) FORCE=1 ;;
  esac
done

ensure_terraform() {
  [[ -f "${TF_DIR}/terraform.tfvars" ]] || {
    echo "ERROR: не найден ${TF_DIR}/terraform.tfvars"
    exit 1
  }

  echo "=== Terraform init ==="
  (cd "${TF_DIR}" && terraform init -input=false)
}

terraform_destroy() {
  echo "=== Terraform destroy ==="
  (cd "${TF_DIR}" && terraform destroy -auto-approve -input=false)
}

cleanup_local() {
  if [[ -f "${INVENTORY}" ]]; then
    echo "Удаление ${INVENTORY}"
    rm -f "${INVENTORY}"
  fi
}

echo "=== destroy: netology-ansible3 ==="
echo ""

ensure_terraform

echo ""
echo "Текущие outputs (если инфраструктура существует):"
if (cd "${TF_DIR}" && terraform output >/dev/null 2>&1); then
  (cd "${TF_DIR}" && terraform output) || true
else
  echo "(выходные значения отсутствуют — state пуст или инфраструктура не создавалась)"
fi
echo ""

if [[ "${FORCE}" != "1" ]]; then
  read -r -p "Удалить все ресурсы проекта в Yandex Cloud? [y/N] " ans
  case "${ans}" in
    y|Y|yes|YES) ;;
    *)
      echo "Отменено."
      exit 0
      ;;
  esac
fi

echo ">>> Шаг 1/2: Terraform destroy"
terraform_destroy

echo ""
echo ">>> Шаг 2/2: Локальная очистка"
cleanup_local

echo ""
echo "=== Готово: инфраструктура удалена ==="
