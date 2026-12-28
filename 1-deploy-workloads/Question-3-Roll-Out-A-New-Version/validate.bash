#!/usr/bin/env bash
# ============================================================================
#  validate.bash — Workloads Q3: Roll Out a New Version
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

WORK="$(lab_workdir wl03)"
NS="$(lab_namespace wl03)"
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

IMAGE="$SERVER/wl03/banking-api:1.1.0"

echo "======================================================"
echo " Checking Workloads Q3: Roll Out a New Version"
echo "   Namespace: $NS   New image: $IMAGE"
echo "======================================================"

revision_2_or_more() { [[ "$(dep banking-api '{.metadata.annotations.deployment\.kubernetes\.io/revision}')" -ge 2 ]]; }
manifest_has_new_tag() { grep -q "wl03/banking-api:1.1.0" "$WORK/deployment.yaml" 2>/dev/null; }
reports_110() { pod_get banking-api / | grep -q '"version":"1.1.0"'; }

# 1. Both versions are in the registry
check "Registry still has wl03/banking-api:1.0.0" \
  has_tag wl03/banking-api 1.0.0
check "Registry has wl03/banking-api:1.1.0" \
  has_tag wl03/banking-api 1.1.0

# 2. The manifest file was updated (not only the cluster)
check "deployment.yaml in the work folder uses the 1.1.0 image" \
  manifest_has_new_tag

# 3. The deployment runs the new image
check_eq "Deployment banking-api runs the 1.1.0 image" "$IMAGE" \
  dep banking-api '{.spec.template.spec.containers[0].image}'

# 4. A safe rolling update
check_eq "Rolling update: maxUnavailable 0, maxSurge 1" "0 1" \
  dep banking-api '{.spec.strategy.rollingUpdate.maxUnavailable} {.spec.strategy.rollingUpdate.maxSurge}'

# 5. Kubernetes rolled it out
check "The deployment has a new revision (2 or more)" \
  revision_2_or_more
check_eq "All 3 replicas are updated and ready" "3 3 3" \
  dep banking-api '{.spec.replicas} {.status.updatedReplicas} {.status.readyReplicas}'

# 6. The new code runs
check "GET / inside a pod reports version 1.1.0" \
  reports_110

lab_summary
