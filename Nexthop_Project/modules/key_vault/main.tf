data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "kv" {
  name                       = var.key_vault.name
  location                   = var.key_vault.location
  resource_group_name        = var.key_vault.resource_group_name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = var.key_vault.sku_name
  soft_delete_retention_days = var.key_vault.soft_delete_retention_days
  purge_protection_enabled   = var.key_vault.purge_protection_enabled
  rbac_authorization_enabled = var.key_vault.rbac_authorization_enabled
  tags                       = var.key_vault.tags

  access_policy {
    tenant_id          = data.azurerm_client_config.current.tenant_id
    object_id          = data.azurerm_client_config.current.object_id
    secret_permissions = var.key_vault.secret_permissions
  }
}

resource "random_password" "pwd" {
  for_each         = toset(var.key_vault.secret_names)
  length           = var.key_vault.password_length
  special          = true
  override_special = "!#%*()-_=+[]"
  min_upper        = 2
  min_lower        = 2
  min_numeric      = 2
  min_special      = 2
}

resource "azurerm_key_vault_secret" "secret" {
  for_each     = toset(var.key_vault.secret_names)
  name         = each.value
  value        = random_password.pwd[each.value].result
  key_vault_id = azurerm_key_vault.kv.id
  content_type = "password"
}
