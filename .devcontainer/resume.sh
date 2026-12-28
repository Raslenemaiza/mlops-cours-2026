#!/usr/bin/env bash
# Reprise de séance : à lancer après chaque démarrage du Codespace.
#   bash .devcontainer/resume.sh
# 1. Démarre les conteneurs du cluster.
# 2. Relance le réseau de kind : Docker peut redistribuer les IP des nœuds au
#    redémarrage, et kindnet garde alors des routes fausses (MLflow n'atteint plus S3).
# 3. Ouvre les port-forwards et attend une vraie réponse (juste après un
#    redémarrage, Kubernetes affiche encore « Ready » avec l'ancien état).
set -uo pipefail
cd "$(dirname "$0")/.."
K="kubectl --context kind-mlops-lab"
for _ in $(seq 30); do docker info >/dev/null 2>&1 && break; sleep 2; done
docker start kind-registry $(kind get nodes --name mlops-lab) >/dev/null

inside() { # MLflow -> S3 à l'intérieur du cluster
  timeout 15 $K -n mlflow exec deploy/mlflow -- python -c \
    "import socket; socket.create_connection(('s3.storage', 8333), 5)" >/dev/null 2>&1
}
outside() { # accès depuis le Codespace
  [ "$(curl -s -m 5 localhost:5000/health)" = "OK" ] &&
    [ "$(curl -s -m 5 -o /dev/null -w '%{http_code}' localhost:8333)" != "000" ]
}
for _ in $(seq 60); do $K get --raw /readyz >/dev/null 2>&1 && break; sleep 2; done
sleep 15 # laisser les nœuds publier leur nouvelle IP
$K -n kube-system rollout restart ds/kindnet ds/kube-proxy >/dev/null
$K -n kube-system rollout status ds/kindnet --timeout=90s >/dev/null
$K -n kube-system rollout status ds/kube-proxy --timeout=90s >/dev/null
for _ in $(seq 20); do
  if inside; then
    outside && { echo "Prêt : S3 :8333, MLflow :5000, réseau du cluster OK"; exit 0; }
    timeout 60 make pf </dev/null >/dev/null 2>&1
  fi
  sleep 5
done
echo "Services indisponibles : kubectl get pods -A" >&2
exit 1
