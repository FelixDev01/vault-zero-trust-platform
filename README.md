# Plataforma de segredos zero-trust

Vault como código + Kubernetes + GitOps: uma aplicação no Kubernetes recebendo
credenciais dinâmicas de banco geradas pelo Vault, com toda a configuração
feita por Terraform e aplicada via pipeline.

## Status
- [x] Fase 1 — Vault em HA (Raft, TLS) no minikube via Helm
- [ ] Fase 1 — PostgreSQL
- [ ] Fase 2 — Vault como código (Terraform)
- [ ] Fase 3 — GitOps (GitHub Actions + OIDC)
- [ ] Fase 4 — App + Vault Secrets Operator
- [ ] Fase 5 — Observabilidade e revogação

## Versões
- Chart Helm `hashicorp/vault`: 0.35.0

## Instalação do Vault
```
helm repo add hashicorp https://helm.releases.hashicorp.com
helm install vault hashicorp/vault -n vault \
  -f platform/vault/values.yaml --version 0.35.0
```
