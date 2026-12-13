data "azurerm_subnet" "bastion_subnets" {
  for_each = var.bastion_hosts

  name                 = each.value.subnet_name
  virtual_network_name = each.value.virtual_network_name
  resource_group_name  = each.value.resource_group_name
}
