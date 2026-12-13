resource "azurerm_resource_group" "rg" {
  for_each = var.rgs

  name     = each.value.rg_name
  location = each.value.rg_location
  tags     = try(each.value.tags, {})
}
