CHART_VERSION := 0.35.0
PROFILE       := vault-lab
TLS_DIR       ?= $(HOME)/lab-tls
SECRETS_DIR   ?= $(HOME)/lab-secrets

.PHONY: up cluster namespaces tls vault postgres unseal status stop destroy

up: cluster namespaces tls vault postgres unseal status

cluster:
	minikube start -p $(PROFILE) --driver=docker --cpus=4 --memory=5120

namespaces:
	kubectl create namespace vault --dry-run=client -o yaml | kubectl apply -f -
	kubectl create namespace database --dry-run=client -o yaml | kubectl apply -f -

tls:
	TLS_DIR=$(TLS_DIR) ./platform/scripts/gen-tls.sh

vault:
	helm repo add hashicorp https://helm.releases.hashicorp.com --force-update
	helm upgrade --install vault hashicorp/vault -n vault \
	  -f platform/vault/values.yaml --version $(CHART_VERSION)

postgres:
	kubectl -n database get secret postgres-admin >/dev/null 2>&1 || \
	  kubectl -n database create secret generic postgres-admin \
	  --from-literal=POSTGRES_PASSWORD="$$(openssl rand -base64 24)"
	kubectl apply -f platform/postgres/

unseal:
	SECRETS_DIR=$(SECRETS_DIR) ./platform/scripts/init-unseal.sh

status:
	kubectl -n vault get pods
	kubectl -n database get pods

stop:
	minikube stop -p $(PROFILE)

destroy:
	minikube delete -p $(PROFILE)