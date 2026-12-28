#!/usr/bin/env bash
# ============================================================================
#  cleanup.bash — Workloads Q3: Roll Out a New Version
# ============================================================================
#  Deletes this question's namespace (with everything in it), its images in
#  the registry and on your jumpbox, and its work folder. The lab cluster
#  stays. Run ./setup.bash to start again from a clean state.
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

echo "Cleaning up Workloads Q3..."
lab_delete_namespace "$NS"
lab_delete_acr_repo "$ACR" wl03/banking-api
lab_delete_image "$SERVER/wl03/banking-api:1.0.0"
lab_delete_image "$SERVER/wl03/banking-api:1.1.0"
lab_delete_workdir "$WORK"
