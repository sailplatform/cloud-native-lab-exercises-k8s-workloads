output "acr_login_server" {
  description = "The registry's address. Image names start with it."
  value       = azurerm_container_registry.acr.login_server
}

output "get_credentials_command" {
  description = "Run this to connect kubectl to the cluster"
  value       = "az aks get-credentials --resource-group ${azurerm_resource_group.lab.name} --name ${azurerm_kubernetes_cluster.aks.name}"
}
