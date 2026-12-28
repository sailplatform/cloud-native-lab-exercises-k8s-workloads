#!/usr/bin/env bash
# ============================================================================
#  validate.bash — Workloads Q1: Deploy the Banking API
# ============================================================================
#  Prints PASS or FAIL for each requirement in problem.md. The exit code is the
#  number of failed checks (0 = all passed).
#
#  This script only READS: your files, the registry (az acr ... show-tags) and
#  the cluster (kubectl get). To call your app it runs a short Python command
#  inside one of your pods (kubectl exec). It never changes anything.
# ============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Find lab-config.sh in this folder or a parent folder, and load it.
find_config() {
  local dir="$SCRIPT_DIR"
  while [[ "$dir" != "/" ]]; do
    if [[ -f "$dir/lab-config.sh" ]]; then echo "$dir/lab-config.sh"; return 0; fi
    dir="$(dirname "$dir")"
  done
  return 1
}
CONFIG="$(find_config)" || { echo "ERROR: could not find lab-config.sh" >&2; exit 1; }
# shellcheck source=/dev/null
source "$CONFIG"

WORK="$(lab_workdir wl01)"
NS="$(lab_namespace wl01)"
ACR="$(lab_acr_name)"
SERVER="$ACR.azurecr.io"

# dep <name> <jsonpath>: read one field of a deployment in this question's namespace.
dep() { lab_kubectl -n "$NS" get deployment "$1" -o jsonpath="$2"; }

# has_tag <repository> <tag>: the registry has this image.
has_tag() { az acr repository show-tags --name "$ACR" --repository "$1" -o tsv 2>/dev/null | grep -qx "$2"; }

# pod_get <deployment> <path>: call the app from INSIDE one of its pods and print the reply.
pod_get() {
  lab_kubectl -n "$NS" exec "deploy/$1" -- python -c \
    "import urllib.request; print(urllib.request.urlopen('http://localhost:8000$2', timeout=30).read().decode())"
}

# pod_predict <deployment> <text>: POST {"text": ...} to /predict inside a pod; print the label.
pod_predict() {
  lab_kubectl -n "$NS" exec "deploy/$1" -- python -c "
import json, sys, urllib.request
req = urllib.request.Request('http://localhost:8000/predict', data=json.dumps({'text': sys.argv[1]}).encode(),
                             headers={'Content-Type': 'application/json'})
print(json.loads(urllib.request.urlopen(req, timeout=60).read())['label'])" "$2"
}

IMAGE="$SERVER/wl01/banking-api:1.0.0"

echo "======================================================"
echo " Checking Workloads Q1: Deploy the Banking API"
echo "   Namespace: $NS   Image: $IMAGE"
echo "======================================================"

no_blanks() { [[ -f "$WORK/banking-api/Dockerfile" ]] && ! grep -q '____' "$WORK/banking-api/Dockerfile"; }

# 1. The Dockerfile is complete
check "banking-api/Dockerfile has no blanks (____) left" \
  no_blanks

# 2. The image is in the registry
check "Registry has the image wl01/banking-api:1.0.0" \
  has_tag wl01/banking-api 1.0.0

# 3. The manifest file
check "Your manifest is saved as deployment.yaml in the work folder" \
  test -f "$WORK/deployment.yaml"

# 4. The deployment
check_eq "Deployment banking-api exists in namespace $NS" "banking-api" \
  dep banking-api '{.metadata.name}'

# 5. Its image
check_eq "It runs the image from your registry" "$IMAGE" \
  dep banking-api '{.spec.template.spec.containers[0].image}'

# 6. Its label
check_eq "Its pods have the label app=banking-api" "banking-api" \
  dep banking-api '{.spec.template.metadata.labels.app}'

# 7. Its port
check_eq "The container port is 8000" "8000" \
  dep banking-api '{.spec.template.spec.containers[0].ports[0].containerPort}'

# 8. Two replicas, both ready
check_eq "2 replicas are ready" "2/2" \
  dep banking-api '{.status.readyReplicas}/{.spec.replicas}'

# 9. The app answers
check_eq "The app answers GET /healthz inside the pod" '{"status":"ok"}' \
  pod_get banking-api /healthz

lab_summary
