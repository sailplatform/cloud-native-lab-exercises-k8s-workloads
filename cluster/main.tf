# ============================================================================
#  The lab cluster: one resource group, one container registry, one two-node
#  AKS cluster, and the permission for the cluster to pull from the registry.
#  Every question in this lab uses this cluster, each in its own namespace.
#
#  Create it:   terraform init && terraform apply
#  Delete it:   terraform destroy     (at the end of the lab, or of the day)
# ============================================================================

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

# Uses the subscription you logged in to with "az login"
provider "azurerm" {
  features {}
}

# Your subscription, used to make a registry name that nobody else has
data "azurerm_client_config" "current" {}

locals {
  # "acrwl" + 8 characters made from your subscription ID.
  # lab-config.sh makes the same name in the same way.
  acr_name = "acrwl${substr(sha256(data.azurerm_client_config.current.subscription_id), 0, 8)}"
}

resource "azurerm_resource_group" "lab" {
  name     = "lab-k8s-workloads-rg"
  location = var.location
  tags = {
    course = "cloud-native"
  }
}

resource "azurerm_container_registry" "acr" {
  name                = local.acr_name
  resource_group_name = azurerm_resource_group.lab.name
  location            = azurerm_resource_group.lab.location
  sku                 = "Basic"
  admin_enabled       = false
}

resource "azurerm_kubernetes_cluster" "aks" {
  name                = "aks-workloads"
  resource_group_name = azurerm_resource_group.lab.name
  location            = azurerm_resource_group.lab.location
  dns_prefix          = "aks-workloads"

  default_node_pool {
    name       = "system"
    node_count = 2
    vm_size    = var.node_vm_size
  }

  # Required since azurerm 5.0. "Manual" means: use the node pool above.
  node_provisioning_profile {
    mode = "Manual"
  }

  identity {
    type = "SystemAssigned"
  }
}

# Let the cluster's nodes (the kubelet identity) pull images from the registry
resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                            = azurerm_container_registry.acr.id
  role_definition_name             = "AcrPull"
  principal_id                     = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id
  skip_service_principal_aad_check = true
}
