#!/usr/bin/env bash
# =============================================================================
# deploy.sh — развёртывание инфраструктуры и Ansible-плейбука
# =============================================================================
#
# Запуск из корня проекта:
#   cd ~/netology/ansible3 && ./deploy.sh
#
#   SKIP_TF=1 ./deploy.sh       # только Ansible (инфраструктура уже создана)
#   SKIP_ANSIBLE=1 ./deploy.sh  # только Terraform
#   ANSIBLE_CHECK=1 ./deploy.sh # пробный запуск Ansible (--check)

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="${ROOT_DIR}/terraform"
ANSIBLE_DIR="${ROOT_DIR}/ansible"
INVENTORY="${ANSIBLE_DIR}/prod.yml"
PLAYBOOK="${ANSIBLE_DIR}/site.yml"
ANSIBLE_CFG="${ANSIBLE_DIR}/ansible.cfg"

SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_ed25519}"
SSH_USER="${SSH_USER:-yc-user}"
SKIP_TF="${SKIP_TF:-0}"
SKIP_ANSIBLE="${SKIP_ANSIBLE:-0}"
ANSIBLE_CHECK="${ANSIBLE_CHECK:-0}"

terraform_infra() {
  [[ -f "${TF_DIR}/terraform.tfvars" ]] || {
    echo "ERROR: не найден ${TF_DIR}/terraform.tfvars"
    echo "  cp terraform/terraform.tfvars.example terraform/terraform.tfvars"
    exit 1
  }

  echo "=== Terraform init ==="
  (cd "${TF_DIR}" && terraform init -input=false)

  echo "=== Terraform apply ==="
  (cd "${TF_DIR}" && terraform apply -auto-approve -input=false)

  echo ""
  echo "=== Terraform outputs ==="
  (cd "${TF_DIR}" && terraform output)
}

load_hosts() {
  CLICKHOUSE_IP="$(cd "${TF_DIR}" && terraform output -raw clickhouse_external_ip)"
  VECTOR_IP="$(cd "${TF_DIR}" && terraform output -raw vector_external_ip)"
  LIGHTHOUSE_IP="$(cd "${TF_DIR}" && terraform output -raw lighthouse_external_ip)"
  LIGHTHOUSE_URL="$(cd "${TF_DIR}" && terraform output -raw lighthouse_url)"

  [[ -n "${CLICKHOUSE_IP}" && -n "${VECTOR_IP}" && -n "${LIGHTHOUSE_IP}" ]] || {
    echo "ERROR: не удалось получить IP из terraform output"
    exit 1
  }
}

wait_for_ssh_one() {
  local ip="$1"
  local name="$2"
  local retries="${SSH_WAIT_RETRIES:-36}"
  local i

  echo "Ожидание SSH: ${name} (${SSH_USER}@${ip})"
  for ((i = 1; i <= retries; i++)); do
    if ssh -i "${SSH_KEY}" \
      -o StrictHostKeyChecking=no \
      -o UserKnownHostsFile=/dev/null \
      -o ConnectTimeout=5 \
      -o BatchMode=yes \
      "${SSH_USER}@${ip}" "echo ok" >/dev/null 2>&1; then
      echo "  SSH готов: ${name} (${i}/${retries})"
      return 0
    fi
    sleep 5
  done

  echo "ERROR: SSH не отвечает на ${name} (${SSH_USER}@${ip})"
  exit 1
}

wait_for_all_ssh() {
  wait_for_ssh_one "${CLICKHOUSE_IP}" "clickhouse"
  wait_for_ssh_one "${VECTOR_IP}" "vector"
  wait_for_ssh_one "${LIGHTHOUSE_IP}" "lighthouse"
}

ansible_deploy() {
  [[ -f "${PLAYBOOK}" ]] || {
    echo "WARN: ${PLAYBOOK} не найден — шаг Ansible пропущен"
    return 0
  }

  [[ -f "${INVENTORY}" ]] || {
    echo "ERROR: файл инвентаризации ${INVENTORY} не найден"
    exit 1
  }

  command -v ansible-playbook >/dev/null 2>&1 || {
    echo "ERROR: ansible-playbook не установлен (sudo apt install ansible)"
    exit 1
  }

  local extra_args=()
  if [[ "${ANSIBLE_CHECK}" == "1" ]]; then
    extra_args+=(--check)
    echo "=== Ansible playbook (пробный запуск, --check) ==="
  else
    echo "=== Ansible playbook ==="
  fi

  export ANSIBLE_CONFIG="${ANSIBLE_CFG}"

  (
    cd "${ANSIBLE_DIR}"
    ansible-playbook -i prod.yml site.yml --diff "${extra_args[@]}"
  )
}

echo "=== deploy: netology-ansible3 ==="
echo ""

if [[ "${SKIP_TF}" != "1" ]]; then
  echo ">>> Шаг 1/3: Terraform"
  terraform_infra
else
  echo ">>> Шаг 1/3: Terraform пропущен (SKIP_TF=1)"
fi

echo ""
echo ">>> Шаг 2/3: Ожидание SSH на всех хостах"
load_hosts
wait_for_all_ssh

echo ""
if [[ "${SKIP_ANSIBLE}" != "1" ]]; then
  echo ">>> Шаг 3/3: Ansible"
  ansible_deploy
else
  echo ">>> Шаг 3/3: Ansible пропущен (SKIP_ANSIBLE=1)"
fi

echo ""
echo "=== Готово ==="
echo "  ClickHouse:  ssh ${SSH_USER}@${CLICKHOUSE_IP}"
echo "  Vector:      ssh ${SSH_USER}@${VECTOR_IP}"
echo "  LightHouse:  ssh ${SSH_USER}@${LIGHTHOUSE_IP}"
echo "  Инвентаризация: ${INVENTORY}"
echo "  LightHouse:  ${LIGHTHOUSE_URL}"
