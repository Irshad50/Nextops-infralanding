resource "azurerm_bastion_host" "bastions" {
  for_each = var.bastion_hosts

  name                = each.value.name
  location            = each.value.location
  resource_group_name = each.value.resource_group_name

  # Private-only Azure Bastion requires Premium SKU and omits public_ip_address_id
  sku               = each.value.sku
  tunneling_enabled = each.value.tunneling_enabled

  ip_configuration {
    name      = "bastion-ip-config"
    subnet_id = data.azurerm_subnet.bastion_subnets[each.key].id
  }

  tags = each.value.tags
}
