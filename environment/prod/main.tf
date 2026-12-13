module "rg" {
  source = "../../modules/azurerm_resource_group"
  rgs    = var.rgs
}

module "vnet" {
  depends_on = [module.rg]
  source     = "../../modules/azurerm_virtual_network"
  vnets      = var.vnets
}

module "subnet" {
  depends_on = [module.vnet]
  source     = "../../modules/azurerm_subnet"
  subnets    = var.subnets
}

module "nsg" {
  depends_on = [module.subnet]
  source     = "../../modules/azurerm_network_security_group"
  nsgs       = var.nsgs
}

module "vms" {
  depends_on           = [module.subnet, module.nsg]
  source               = "../../modules/azurerm_linux_virtual_machine"
  virtual_machines     = var.virtual_machines
  admin_ssh_public_key = var.admin_ssh_public_key
}

module "bastion" {
  depends_on    = [module.subnet]
  source        = "../../modules/azurerm_bastion_host"
  bastion_hosts = var.bastion_hosts
}

module "key_vault" {
  depends_on = [module.subnet]
  source     = "../../modules/azurerm_key_vault"
  key_vaults = var.key_vaults
}

module "role_assignments" {
  depends_on       = [module.key_vault, module.vms]
  source           = "../../modules/azurerm_role_assignment"
  role_assignments = var.role_assignments
}

module "monitoring" {
  depends_on               = [module.rg]
  source                   = "../../modules/azurerm_log_analytics_workspace"
  log_analytics_workspaces = var.log_analytics_workspaces
}
