#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TLS_DIR="${TLS_DIR:-$HOME/lab-tls}"
NS="vault"

mkdir -p "$TLS_DIR" && chmod 700 "$TLS_DIR"
cd "$TLS_DIR"

if [[ ! -f ca.key ]]; then
  echo ">> Criando a CA do laboratorio"
  openssl genrsa -out ca.key 4096
  chmod 600 ca.key
  openssl req -x509 -new -key ca.key -sha256 -days 365 \
    -subj "/CN=Lab Vault CA" -out ca.crt
else
  echo ">> CA ja existe, reutilizando"
fi

if [[ -f vault.crt ]] && openssl x509 -checkend 604800 -noout -in vault.crt >/dev/null; then
  echo ">> Certificado do Vault ainda valido por mais de 7 dias, mantendo"
else
  echo ">> Emitindo o certificado do Vault"
  openssl genrsa -out vault.key 2048
  openssl req -new -key vault.key -config "$SCRIPT_DIR/vault-cert.cnf" -out vault.csr
  openssl x509 -req -in vault.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
    -days 90 -sha256 -extensions v3_req -extfile "$SCRIPT_DIR/vault-cert.cnf" \
    -out vault.crt
fi

openssl verify -CAfile ca.crt vault.crt

echo ">> Publicando o Secret vault-tls"
kubectl -n "$NS" create secret generic vault-tls \
  --from-file=vault.crt --from-file=vault.key --from-file=ca.crt \
  --dry-run=client -o yaml | kubectl apply -f -