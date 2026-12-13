variable "rgs" {}
variable "vnets" {}
variable "subnets" {}
variable "nsgs" {}
variable "virtual_machines" {}
variable "bastion_hosts" {}
variable "key_vaults" {}
variable "role_assignments" {}
variable "log_analytics_workspaces" {}

variable "admin_ssh_public_key" {
  description = "SSH public key for private Linux VMs (no password authentication)"
  type        = string
}
