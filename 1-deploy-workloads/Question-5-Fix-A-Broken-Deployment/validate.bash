#!/usr/bin/env bash
# ============================================================================
#  validate.bash — Workloads Q5: Fix a Broken Deployment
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

WORK="$(lab_workdir wl05)"
NS="$(lab_namespace wl05)"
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

IMAGE="$SERVER/wl05/banking-api:1.0.0"

echo "======================================================"
echo " Checking Workloads Q5: Fix a Broken Deployment"
echo "   Namespace: $NS   Deployment: banking-api"
echo "======================================================"

# memory_limit_ok: the memory limit is at least 128Mi.
memory_limit_ok() {
  local v
  v="$(dep banking-api '{.spec.template.spec.containers[0].resources.limits.memory}')"
  "${LAB_PYTHON:-python3}" - "$v" <<'PY'
import re, sys
m = re.fullmatch(r"(\d+)(Mi|Gi|M|G)", sys.argv[1] or "")
mib = 0 if not m else int(m[1]) * {"Mi": 1, "M": 0.95, "Gi": 1024, "G": 953}[m[2]]
sys.exit(0 if mib >= 128 else 1)
PY
}
manifest_fixed() { grep -q "/healthz" "$WORK/deployment.yaml" 2>/dev/null && grep -q "wl05/banking-api:1.0.0" "$WORK/deployment.yaml"; }

# 1. The fixes are in the manifest file, not only in the cluster
check "deployment.yaml in the work folder has the fixes (image tag 1.0.0, /healthz)" \
  manifest_fixed

# 2. The image exists
check_eq "The deployment uses an image that exists: $IMAGE" "$IMAGE" \
  dep banking-api '{.spec.template.spec.containers[0].image}'

# 3. Enough memory
check "The memory limit is at least 128Mi" \
  memory_limit_ok

# 4. The right health endpoint
check_eq "The readiness probe calls /healthz on port 8000" "/healthz 8000" \
  dep banking-api '{.spec.template.spec.containers[0].readinessProbe.httpGet.path} {.spec.template.spec.containers[0].readinessProbe.httpGet.port}'

# 5. Healthy
check_eq "2 replicas are ready" "2/2" \
  dep banking-api '{.status.readyReplicas}/{.spec.replicas}'
check_eq "The deployment is Available" "True" \
  dep banking-api '{.status.conditions[?(@.type=="Available")].status}'

# 6. The app answers
check_eq "The app answers GET /healthz inside the pod" '{"status":"ok"}' \
  pod_get banking-api /healthz

lab_summary
