resource "azurerm_key_vault" "key_vaults" {
  for_each = var.key_vaults

  name                          = each.value.name
  location                      = each.value.location
  resource_group_name           = each.value.resource_group_name
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = each.value.sku_name
  rbac_authorization_enabled    = each.value.rbac_authorization_enabled
  soft_delete_retention_days    = each.value.soft_delete_retention_days
  purge_protection_enabled      = each.value.purge_protection_enabled
  public_network_access_enabled = true

  network_acls {
    default_action = each.value.default_action
    bypass         = each.value.bypass
    virtual_network_subnet_ids = [
      data.azurerm_subnet.backend_subnet[each.key].id,
      data.azurerm_subnet.agent_subnet[each.key].id,
    ]
  }

  tags = each.value.tags
}

resource "azurerm_role_assignment" "kv_admin" {
  for_each = var.key_vaults

  scope                = azurerm_key_vault.key_vaults[each.key].id
  role_definition_name = "Key Vault Administrator"
  principal_id         = data.azurerm_client_config.current.object_id
}
