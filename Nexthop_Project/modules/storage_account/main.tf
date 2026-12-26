# Random 3-digit suffix (100-999) so the storage name is globally unique
resource "random_integer" "suffix" {
  for_each = var.storage_accounts
  min      = 100
  max      = 999
}

resource "azurerm_storage_account" "sa" {
  for_each                 = var.storage_accounts
  name                     = "${each.value.name_prefix}${random_integer.suffix[each.key].result}"
  resource_group_name      = each.value.resource_group_name
  location                 = each.value.location
  account_tier             = each.value.account_tier
  account_replication_type = each.value.account_replication_type
  tags                     = each.value.tags
}
