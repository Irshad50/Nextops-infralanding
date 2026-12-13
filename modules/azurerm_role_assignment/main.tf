resource "azurerm_role_assignment" "roles" {
  for_each = var.role_assignments

  scope                = data.azurerm_key_vault.key_vaults[each.key].id
  role_definition_name = each.value.role_definition_name
  principal_id         = data.azurerm_virtual_machine.vms[each.key].identity[0].principal_id
}
