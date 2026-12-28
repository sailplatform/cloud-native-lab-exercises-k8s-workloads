#!/usr/bin/env bash
# ============================================================================
#  validate.bash — Workloads Q4: Package an Emotion Detector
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

WORK="$(lab_workdir wl04)"
NS="$(lab_namespace wl04)"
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

IMAGE="$SERVER/wl04/emotion-api:1.0.0"

echo "======================================================"
echo " Checking Workloads Q4: Package an Emotion Detector"
echo "   Namespace: $NS   Image: $IMAGE"
echo "======================================================"

two_stages() { [[ "$(grep -Eci '^[[:space:]]*FROM[[:space:]]' "$WORK/emotion-api/Dockerfile" 2>/dev/null)" -ge 2 ]]; }
ignores() { grep -Eq "^$1/?[[:space:]]*$" "$WORK/emotion-api/.dockerignore" 2>/dev/null; }
ignores_venv_and_model() { ignores '\.venv' && ignores model; }
not_root() {
  local uid
  uid="$(lab_kubectl -n "$NS" exec deploy/emotion-api -- id -u 2>/dev/null)"
  [[ -n "$uid" && "$uid" != "0" ]]
}

# 1. A multi-stage Dockerfile
check "emotion-api/Dockerfile has two stages (two FROM lines)" \
  two_stages

# 2. Local files stay out of the image
check "emotion-api/.dockerignore lists .venv and model" \
  ignores_venv_and_model

# 3. The image is in the registry
check "Registry has the image wl04/emotion-api:1.0.0" \
  has_tag wl04/emotion-api 1.0.0

# 4. The deployment and its image
check_eq "Deployment emotion-api in namespace $NS runs your image" "$IMAGE" \
  dep emotion-api '{.spec.template.spec.containers[0].image}'

# 5. A readiness probe
check_eq "A readiness probe calls GET /healthz on port 8000" "/healthz 8000" \
  dep emotion-api '{.spec.template.spec.containers[0].readinessProbe.httpGet.path} {.spec.template.spec.containers[0].readinessProbe.httpGet.port}'

# 6. Resource requests
check_eq "The container requests 250m CPU and 1Gi memory" "250m 1Gi" \
  dep emotion-api '{.spec.template.spec.containers[0].resources.requests.cpu} {.spec.template.spec.containers[0].resources.requests.memory}'

# 7. Ready
check_eq "2 replicas are ready" "2/2" \
  dep emotion-api '{.status.readyReplicas}/{.spec.replicas}'

# 8. Not root
check "The app runs as a normal user, not root" \
  not_root

# 9. The model answers
check_eq "POST /predict \"I am so happy today!\" returns joy" "joy" \
  pod_predict emotion-api "I am so happy today!"

lab_summary
