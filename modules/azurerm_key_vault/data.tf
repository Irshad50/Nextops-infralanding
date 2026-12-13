data "azurerm_client_config" "current" {}

data "azurerm_subnet" "backend_subnet" {
  for_each = var.key_vaults

  name                 = each.value.backend_subnet_name
  virtual_network_name = each.value.virtual_network_name
  resource_group_name  = each.value.resource_group_name
}

data "azurerm_subnet" "agent_subnet" {
  for_each = var.key_vaults

  name                 = each.value.agent_subnet_name
  virtual_network_name = each.value.virtual_network_name
  resource_group_name  = each.value.resource_group_name
}
