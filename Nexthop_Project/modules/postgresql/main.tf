resource "azurerm_private_dns_zone" "pg" {
  name                = var.postgresql.private_dns_zone_name
  resource_group_name = var.postgresql.resource_group_name
  tags                = var.postgresql.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "pg" {
  name                = "${var.postgresql.name}-vnet-link"
  private_dns_zone_id = azurerm_private_dns_zone.pg.id
  virtual_network_id  = var.virtual_network_id
}

resource "azurerm_postgresql_flexible_server" "pg" {
  name                          = var.postgresql.name
  location                      = var.postgresql.location
  resource_group_name           = var.postgresql.resource_group_name
  version                       = var.postgresql.version
  sku_name                      = var.postgresql.sku_name
  storage_mb                    = var.postgresql.storage_mb
  administrator_login           = var.postgresql.admin_username
  administrator_password        = var.admin_password # comes from Key Vault
  delegated_subnet_id           = var.subnet_id
  private_dns_zone_id           = azurerm_private_dns_zone.pg.id
  public_network_access_enabled = var.postgresql.public_network_access_enabled
  backup_retention_days         = var.postgresql.backup_retention_days
  tags                          = var.postgresql.tags

  depends_on = [azurerm_private_dns_zone_virtual_network_link.pg]

  lifecycle {
    ignore_changes = [zone]
  }
}

resource "azurerm_postgresql_flexible_server_database" "db" {
  for_each  = toset(var.postgresql.databases)
  name      = each.value
  server_id = azurerm_postgresql_flexible_server.pg.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

resource "azurerm_postgresql_flexible_server_configuration" "extensions" {
  name      = "azure.extensions"
  server_id = azurerm_postgresql_flexible_server.pg.id
  value     = var.postgresql.allowed_extensions
}
