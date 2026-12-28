#!/usr/bin/env bash
# ============================================================================
#  setup.bash — Workloads Q5: Fix a Broken Deployment
# ============================================================================
#  1. Checks your tools, your Azure login and the lab cluster.
#  2. Copies the banking-api source code and a BROKEN manifest into your work
#     folder, creates the namespace wl05, pushes the image and applies the
#     manifest. Finding and fixing what is wrong is the exercise.
#  3. Prints the names that validate.bash will check.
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

echo "======================================================"
echo " Workloads Q5 — Fix a Broken Deployment"
echo "======================================================"
lab_preflight
lab_preflight_tools docker kubectl
lab_preflight_cluster
if ! az acr show --name "$ACR" >/dev/null 2>&1; then
  echo "  [X] The lab registry '$ACR' does not exist. Create the lab cluster first (cluster/README.md)."
  exit 1
fi
echo "  [OK] Registry: $SERVER"
lab_copy_starter "$SCRIPT_DIR/starter" "$WORK"
lab_ensure_namespace "$NS"

has_image_tag() { az acr repository show-tags --name "$ACR" --repository "$1" -o tsv 2>/dev/null | grep -qx "$2"; }

# Push the app's image, then apply the BROKEN manifest.
# (Doing this is part of Question 1. Here it only prepares the starting state.)
echo "  Building and pushing wl05/banking-api:1.0.0. This takes about a minute..."
if ! az acr login --name "$ACR" >/dev/null 2>&1; then
  echo "  [X] az acr login failed. Is Docker running?"
  exit 1
fi
if ! has_image_tag wl05/banking-api 1.0.0; then
  docker build -q --platform "$LAB_PLATFORM" -t "$SERVER/wl05/banking-api:1.0.0" "$WORK/banking-api" >/dev/null \
    && docker push -q "$SERVER/wl05/banking-api:1.0.0" >/dev/null \
    || { echo "  [X] Building or pushing the image failed."; exit 1; }
fi
echo "  [OK] Image $SERVER/wl05/banking-api:1.0.0 is in the registry."
sed -i.bak "s|ACR_SERVER|$SERVER|g" "$WORK/deployment.yaml" && rm -f "$WORK/deployment.yaml.bak"
lab_kubectl apply -f "$WORK/deployment.yaml" >/dev/null
echo "  [OK] Applied $WORK/deployment.yaml (the starting state)."

echo "------------------------------------------------------"
echo " Work folder : $WORK"
echo " Namespace   : $NS"
echo " Registry    : $SERVER"
echo " Deployment  : banking-api (it does not work yet)"
echo "------------------------------------------------------"
echo " Next:  cd $WORK"
echo " Read problem.md, then solve the task. Check with:  ./validate.bash"
echo "======================================================"
