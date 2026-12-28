variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "centralus"
}

variable "node_vm_size" {
  description = "Size of each node: 2 vCPUs and 8 GB RAM"
  type        = string
  default     = "Standard_B2s_v2"
}
