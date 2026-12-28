#!/usr/bin/env bash
# Outils du Lab 0, mêmes versions que infra/vagrant/playbook.yml et infra/versions.env.
set -euo pipefail
cd "$(dirname "$0")/.."
KIND_VERSION=$(sed -n 's/^KIND_VERSION=\([^[:space:]]*\).*/\1/p' infra/versions.env)
KUBECTL_VERSION=v1.37.1 HELM_VERSION=v4.3.0 K9S_VERSION=v0.51.0 UV_VERSION=0.12.23
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
get() { curl -fsSL --retry 3 "$1" -o "$2"; }
get "https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/amd64/kubectl" "$T/kubectl" & p1=$!
get "https://github.com/kubernetes-sigs/kind/releases/download/$KIND_VERSION/kind-linux-amd64" "$T/kind" & p2=$!
get "https://get.helm.sh/helm-$HELM_VERSION-linux-amd64.tar.gz" "$T/helm.tgz" & p3=$!
get "https://github.com/derailed/k9s/releases/download/$K9S_VERSION/k9s_Linux_amd64.tar.gz" "$T/k9s.tgz" & p4=$!
for p in $p1 $p2 $p3 $p4; do wait "$p"; done
tar -xzf "$T/helm.tgz" -C "$T" --strip-components=1 linux-amd64/helm
tar -xzf "$T/k9s.tgz" -C "$T" k9s
sudo install -m 0755 "$T/kubectl" "$T/kind" "$T/helm" "$T/k9s" /usr/local/bin/
sudo apt-get update -qq && sudo apt-get install -y -qq make jq unzip socat python3 >/dev/null
curl -LsSf "https://astral.sh/uv/$UV_VERSION/install.sh" | sh
kubectl version --client | head -1; helm version --short; kind version; "$HOME/.local/bin/uv" --version
