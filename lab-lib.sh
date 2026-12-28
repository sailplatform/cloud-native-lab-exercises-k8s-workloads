#!/usr/bin/env bash
# ============================================================================
#  lab-lib.sh — helpers used by setup.bash, validate.bash and cleanup.bash
# ============================================================================
#  You do not need to edit this file. Read it if you are curious: every
#  validate check is just an `az ... --query ... -o tsv` call compared with
#  the value the problem asks for.
# ============================================================================

# --- preflight ---------------------------------------------------------------
# Stop with a clear message if the Azure CLI is missing or you are not logged in.
lab_preflight() {
  if ! command -v az >/dev/null 2>&1; then
    echo "  [X] The Azure CLI (az) is not installed."
    echo "      Install it: https://learn.microsoft.com/cli/azure/install-azure-cli-linux"
    exit 1
  fi
  if ! az account show >/dev/null 2>&1; then
    echo "  [X] You are not logged in. Run:  az login --use-device-code"
    exit 1
  fi
  echo "  [OK] Azure CLI is installed. Subscription: $(az account show --query name -o tsv 2>/dev/null)"
}

# --- PASS/FAIL checks --------------------------------------------------------
LAB_PASS=0
LAB_FAIL=0

# check "<description>" <command...>
#   PASS if the command succeeds (exit code 0).
check() {
  local description="$1"; shift
  if "$@" >/dev/null 2>&1; then
    echo "  PASS: $description"; LAB_PASS=$((LAB_PASS + 1))
  else
    echo "  FAIL: $description"; LAB_FAIL=$((LAB_FAIL + 1))
  fi
}

# check_eq "<description>" "<expected value>" <command that prints one value...>
#   PASS if the command prints exactly the expected value.
#   On FAIL it shows what it found, which helps you fix the problem.
check_eq() {
  local description="$1" expected="$2"; shift 2
  local actual
  actual="$("$@" 2>/dev/null | tr -d '\r')"
  if [[ "$actual" == "$expected" ]]; then
    echo "  PASS: $description"; LAB_PASS=$((LAB_PASS + 1))
  else
    echo "  FAIL: $description"
    echo "        expected: ${expected}"
    echo "        found:    ${actual:-(nothing)}"
    LAB_FAIL=$((LAB_FAIL + 1))
  fi
}

# Print the result line and exit with the number of failed checks (0 = all passed).
lab_summary() {
  local total=$((LAB_PASS + LAB_FAIL))
  echo ""
  echo "Results: ${LAB_PASS}/${total} passed, ${LAB_FAIL} failed"
  if [[ $LAB_FAIL -eq 0 ]]; then
    echo "All checks passed. Now close solution.md (if you opened it) and try the task again"
    echo "from the start on your own. When you are done, run:  ./cleanup.bash"
  else
    echo "Some checks failed. Read the FAIL lines above. Still stuck? Read solution.md."
  fi
  exit "$LAB_FAIL"
}

# --- cleanup -----------------------------------------------------------------
# Delete a resource group (and everything in it) if it exists.
lab_delete_rg() {
  local rg="$1"
  if [[ "$(az group exists --name "$rg" 2>/dev/null)" == "true" ]]; then
    az group delete --name "$rg" --yes --no-wait
    echo "[OK] Deletion of '$rg' has started. It runs in the background."
    echo "     Check later with:  az group exists --name $rg   # expect: false"
  else
    echo "[OK] Resource group '$rg' does not exist. Nothing to clean up."
  fi
}

# ============================================================================
#  Local labs: questions that run on your jumpbox (Python, Poetry, Docker)
#  instead of creating Azure resources. Each question works in its own folder,
#  given by lab_workdir <slug> in lab-config.sh.
# ============================================================================

# lab_preflight_tools <command...>
#   Stop with a clear message if a tool is missing. The course setup primer
#   shows how to install each one.
lab_preflight_tools() {
  local tool missing=0
  for tool in "$@"; do
    if command -v "$tool" >/dev/null 2>&1; then
      echo "  [OK] $tool is installed."
    else
      echo "  [X] $tool is not installed. See the course setup primer (Lab Environment Setup)."
      missing=1
    fi
  done
  if [[ "$missing" -ne 0 ]]; then exit 1; fi
  if [[ " $* " == *" docker "* ]] && ! docker info >/dev/null 2>&1; then
    echo "  [X] docker is installed, but you cannot use it. Is the Docker service running, and"
    echo "      did you log out and back in after joining the docker group?"
    exit 1
  fi
}

# lab_copy_starter <from-folder> <to-folder>
#   Copy a question's starting files into its work folder. Existing work is
#   kept: if the folder already exists, nothing is copied (safe to run twice).
lab_copy_starter() {
  local from="$1" to="$2"
  if [[ -d "$to" ]]; then
    echo "  [OK] '$to' already exists. Keeping your work."
    return 0
  fi
  mkdir -p "$(dirname "$to")"
  cp -R "$from" "$to"
  echo "  [OK] Starting files copied to '$to'."
}

# lab_make_tmpdir
#   Create a temporary folder in LAB_TMP. It is deleted when the script ends.
#   validate.bash uses it to test a COPY of your work, never your work itself.
lab_make_tmpdir() {
  LAB_TMP="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$LAB_TMP'" EXIT
}

# lab_delete_workdir <folder>
#   Delete a question's work folder, but only if it is inside LAB_WORK_ROOT.
lab_delete_workdir() {
  local dir="$1"
  case "$dir" in
    "$LAB_WORK_ROOT"/?*) ;;
    *) echo "[X] Refusing to delete '$dir': it is not inside $LAB_WORK_ROOT."; return 1 ;;
  esac
  if [[ -d "$dir" ]]; then
    rm -rf "$dir"
    echo "[OK] Deleted the work folder '$dir'."
  else
    echo "[OK] Work folder '$dir' does not exist. Nothing to clean up."
  fi
}

# lab_delete_container <name>   Stop and delete a container if it exists.
lab_delete_container() {
  if docker container inspect "$1" >/dev/null 2>&1; then
    docker rm -f "$1" >/dev/null
    echo "[OK] Deleted the container '$1'."
  else
    echo "[OK] Container '$1' does not exist."
  fi
}

# lab_delete_image <name:tag>   Delete an image tag if it exists.
lab_delete_image() {
  if docker image inspect "$1" >/dev/null 2>&1; then
    docker rmi "$1" >/dev/null
    echo "[OK] Deleted the image '$1'."
  else
    echo "[OK] Image '$1' does not exist."
  fi
}

# lab_toml_get <file.toml> <dotted.key>
#   Print one value from a TOML file, e.g.  lab_toml_get pyproject.toml project.name
#   Lists print one item per line. true/false print in lower case.
lab_toml_get() {
  "${LAB_PYTHON:-python3}" - "$1" "$2" <<'PY'
import sys, tomllib
data = tomllib.load(open(sys.argv[1], "rb"))
for part in sys.argv[2].split("."):
    data = data[part]
if isinstance(data, list):
    print("\n".join(str(x) for x in data))
elif isinstance(data, bool):
    print(str(data).lower())
else:
    print(data)
PY
}

# ============================================================================
#  Azure + Kubernetes labs: Terraform, container registries and AKS clusters
# ============================================================================

# lab_suffix
#   Print 8 letters and digits made from your subscription ID. Registry names
#   must be unique in all of Azure, so lab registry names end with this.
#   It is the same every time, so all scripts agree on the name.
lab_suffix() {
  az account show --query id -o tsv 2>/dev/null | tr -d '\r\n' \
    | "${LAB_PYTHON:-python3}" -c 'import hashlib, sys; print(hashlib.sha256(sys.stdin.read().encode()).hexdigest()[:8])'
}

# lab_kubectl <args...>
#   Run kubectl against the lab's cluster (LAB_KUBE_CONTEXT), whatever your
#   current context is.
lab_kubectl() {
  kubectl --context "$LAB_KUBE_CONTEXT" --request-timeout=20s "$@"
}

# lab_preflight_cluster
#   Stop with a clear message if kubectl is missing, or if the lab's cluster
#   is not in your kubeconfig or does not answer.
lab_preflight_cluster() {
  if ! command -v kubectl >/dev/null 2>&1; then
    echo "  [X] kubectl is not installed. Install it:  sudo az aks install-cli"
    exit 1
  fi
  if ! kubectl config get-contexts -o name 2>/dev/null | grep -qx "$LAB_KUBE_CONTEXT"; then
    echo "  [X] Your kubeconfig has no context '$LAB_KUBE_CONTEXT'. Create the lab cluster"
    echo "      (see cluster/README.md), then run:"
    echo "      az aks get-credentials --resource-group $LAB_CLUSTER_RG --name $LAB_CLUSTER"
    exit 1
  fi
  if ! lab_kubectl get nodes >/dev/null 2>&1; then
    echo "  [X] The cluster '$LAB_CLUSTER' does not answer. Is it running?"
    echo "      Check:  az aks show -g $LAB_CLUSTER_RG -n $LAB_CLUSTER --query powerState.code -o tsv"
    exit 1
  fi
  echo "  [OK] Cluster '$LAB_CLUSTER' answers. Nodes: $(lab_kubectl get nodes --no-headers 2>/dev/null | wc -l | tr -d ' ')"
}

# lab_ensure_namespace <name>   Create a namespace if it does not exist yet.
lab_ensure_namespace() {
  # A namespace from an earlier cleanup.bash may still be deleting. Wait for it.
  local i
  for i in $(seq 1 60); do
    [[ "$(lab_kubectl get namespace "$1" -o jsonpath='{.status.phase}' 2>/dev/null)" == "Terminating" ]] || break
    [[ $i -eq 1 ]] && echo "  ... The namespace '$1' from an earlier run is still being deleted. Waiting."
    sleep 5
  done
  if lab_kubectl get namespace "$1" >/dev/null 2>&1; then
    echo "  [OK] Namespace '$1' already exists."
  else
    lab_kubectl create namespace "$1" >/dev/null
    echo "  [OK] Created the namespace '$1'."
  fi
}

# lab_delete_namespace <name>
#   Delete a namespace and everything in it. Kubernetes finishes in the background.
lab_delete_namespace() {
  if lab_kubectl get namespace "$1" >/dev/null 2>&1; then
    lab_kubectl delete namespace "$1" --wait=false >/dev/null
    echo "[OK] Deletion of the namespace '$1' has started."
  else
    echo "[OK] Namespace '$1' does not exist."
  fi
}

# lab_delete_acr_repo <registry> <repository>   Delete an image repository and all its tags.
# lab_delete_cluster_object <kind> <name>: delete a cluster-wide object (a
# PersistentVolume, an admission policy ...). Deleting a namespace does not
# delete these.
lab_delete_cluster_object() {
  if lab_kubectl get "$1" "$2" >/dev/null 2>&1; then
    lab_kubectl delete "$1" "$2" --wait=false >/dev/null
    echo "[OK] Deletion of the $1 '$2' has started."
  else
    echo "[OK] The $1 '$2' does not exist."
  fi
}

lab_delete_acr_repo() {
  if az acr repository show --name "$1" --repository "$2" >/dev/null 2>&1; then
    az acr repository delete --name "$1" --repository "$2" --yes >/dev/null
    echo "[OK] Deleted the image repository '$2' from '$1'."
  else
    echo "[OK] Image repository '$2' does not exist in '$1'."
  fi
}

# lab_delete_kube_context <name>
#   Remove a cluster's context, cluster and user entries from your kubeconfig.
lab_delete_kube_context() {
  if kubectl config get-contexts -o name 2>/dev/null | grep -qx "$1"; then
    local cluster user
    cluster="$(kubectl config view -o jsonpath="{.contexts[?(@.name=='$1')].context.cluster}")"
    user="$(kubectl config view -o jsonpath="{.contexts[?(@.name=='$1')].context.user}")"
    kubectl config delete-context "$1" >/dev/null
    [[ -n "$cluster" ]] && kubectl config delete-cluster "$cluster" >/dev/null 2>&1
    [[ -n "$user" ]] && kubectl config delete-user "$user" >/dev/null 2>&1
    echo "[OK] Removed '$1' from your kubeconfig."
  else
    echo "[OK] Your kubeconfig has no context '$1'."
  fi
}
