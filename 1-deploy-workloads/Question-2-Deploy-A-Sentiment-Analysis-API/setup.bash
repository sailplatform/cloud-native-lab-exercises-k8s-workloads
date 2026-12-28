#!/usr/bin/env bash
# ============================================================================
#  setup.bash — Workloads Q2: Deploy a Sentiment Analysis API
# ============================================================================
#  1. Checks your tools, your Azure login and the lab cluster.
#  2. Copies the sentiment-api source code, with an unfinished Dockerfile,
#     into your work folder, and creates the namespace wl02.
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

WORK="$(lab_workdir wl02)"
NS="$(lab_namespace wl02)"
ACR="$(lab_acr_name)"
SERVER="$ACR.azurecr.io"

echo "======================================================"
echo " Workloads Q2 — Deploy a Sentiment Analysis API"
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

echo "------------------------------------------------------"
echo " Work folder : $WORK"
echo " Namespace   : $NS"
echo " Registry    : $SERVER"
echo " Image       : $SERVER/wl02/sentiment-api:1.0.0"
echo "------------------------------------------------------"
echo " Next:  cd $WORK"
echo " Read problem.md, then solve the task. Check with:  ./validate.bash"
echo "======================================================"
