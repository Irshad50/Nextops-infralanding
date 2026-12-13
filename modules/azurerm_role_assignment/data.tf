data "azurerm_key_vault" "key_vaults" {
  for_each = var.role_assignments

  name                = each.value.key_vault_name
  resource_group_name = each.value.resource_group_name
}

data "azurerm_virtual_machine" "vms" {
  for_each = var.role_assignments

  name                = each.value.vm_name
  resource_group_name = each.value.resource_group_name
}
