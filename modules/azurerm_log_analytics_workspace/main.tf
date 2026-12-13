resource "azurerm_log_analytics_workspace" "workspaces" {
  for_each = var.log_analytics_workspaces

  name                = each.value.name
  location            = each.value.location
  resource_group_name = each.value.resource_group_name
  sku                 = try(each.value.sku, "PerGB2018")
  retention_in_days   = try(each.value.retention_in_days, 30)
  tags                = try(each.value.tags, {})
}
