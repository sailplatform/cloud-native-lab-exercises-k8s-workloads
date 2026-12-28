#!/usr/bin/env bash
# ============================================================================
#  lab-config.sh — shared settings for the Running Workloads on Kubernetes lab
# ============================================================================
#  Every setup.bash, validate.bash and cleanup.bash sources this file. That way
#  all scripts of a question agree on WHICH cluster, registry and namespace
#  they use.
#
#  All questions share ONE cluster and ONE registry, created by the Terraform
#  files in cluster/. Each question works in its own namespace (wl01, wl02 ...)
#  and pushes its images to its own folder in the registry (wl01/..., ...).
#
#  You can change a value for one run only, without editing this file:
#      LAB_WORK_ROOT=/tmp/lab ./setup.bash
# ============================================================================

# The lab cluster (see cluster/main.tf). Change these only if you changed them there.
export LAB_CLUSTER_RG="${LAB_CLUSTER_RG:-lab-k8s-workloads-rg}"
export LAB_CLUSTER="${LAB_CLUSTER:-aks-workloads}"
# az aks get-credentials names the kubectl context after the cluster.
export LAB_KUBE_CONTEXT="${LAB_KUBE_CONTEXT:-$LAB_CLUSTER}"

# AKS nodes use Intel/AMD processors. Images are always built for them, even
# on a Mac with Apple silicon.
export LAB_PLATFORM="${LAB_PLATFORM:-linux/amd64}"

# Your source code, Dockerfiles and manifests go in a work folder per
# question, outside this repo.
export LAB_WORK_ROOT="${LAB_WORK_ROOT:-$HOME/lab-work}"
export LAB_TOPIC="k8s-workloads"

# Work folder for a question.
#   lab_workdir wl01   ->   ~/lab-work/k8s-workloads-wl01
lab_workdir() {
  echo "${LAB_WORK_ROOT}/${LAB_TOPIC}-$1"
}

# Kubernetes namespace for a question: the slug itself.
#   lab_namespace wl01   ->   wl01
lab_namespace() {
  echo "$1"
}

# The lab registry: "acrwl" + 8 characters made from your subscription ID.
# cluster/main.tf makes the same name in the same way.
lab_acr_name() {
  echo "acrwl$(lab_suffix)"
}

# Shared helpers for the scripts (preflight, PASS/FAIL checks).
# shellcheck source=lab-lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lab-lib.sh"
