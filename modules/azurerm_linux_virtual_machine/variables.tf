variable "virtual_machines" {}

variable "admin_ssh_public_key" {
  description = "Default SSH public key applied when per-VM ssh_public_key is not specified"
  type        = string
  default     = null
}
