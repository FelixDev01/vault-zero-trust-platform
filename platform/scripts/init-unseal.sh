#!/usr/bin/env bash
set -euo pipefail

SECRETS_DIR="${SECRETS_DIR:-$HOME/lab-secrets}"
INIT_FILE="$SECRETS_DIR/vault-init.json"
NS="vault"
PODS=(vault-0 vault-1 vault-2)

mkdir -p "$SECRETS_DIR" && chmod 700 "$SECRETS_DIR"

vault_status() {
  kubectl -n "$NS" exec "$1" -- vault status -format=json 2>/dev/null || true
}

echo ">> Aguardando os pods do Vault responderem"
for pod in "${PODS[@]}"; do
  until vault_status "$pod" | jq -e 'has("initialized")' >/dev/null 2>&1; do
    sleep 3
  done
done

if [[ "$(vault_status vault-0 | jq -r .initialized)" == "false" ]]; then
  if [[ -f "$INIT_FILE" ]]; then
    echo "ERRO: o Vault não está inicializado, mas $INIT_FILE já existe."
    echo "Esse arquivo é de um cluster antigo. Mova ou apague antes de continuar."
    exit 1
  fi
  echo ">> Inicializando o Vault"
  kubectl -n "$NS" exec vault-0 -- vault operator init -format=json > "$INIT_FILE"
  chmod 600 "$INIT_FILE"
fi

for pod in "${PODS[@]}"; do
  if [[ "$(vault_status "$pod" | jq -r .sealed)" == "true" ]]; then
    echo ">> Unseal de $pod"
    for i in 0 1 2; do
      kubectl -n "$NS" exec "$pod" -- vault operator unseal \
        "$(jq -r ".unseal_keys_b64[$i]" "$INIT_FILE")" >/dev/null
    done
  else
    echo ">> $pod ja esta unsealed"
  fi
  sleep 3 
done

kubectl -n "$NS" get pods