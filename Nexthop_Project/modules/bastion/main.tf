resource "azurerm_bastion_host" "bastion" {
  for_each            = var.bastions
  name                = each.value.name
  location            = each.value.location
  resource_group_name = each.value.resource_group_name
  sku                 = each.value.sku
  tunneling_enabled   = each.value.tunneling_enabled
  ip_connect_enabled  = each.value.ip_connect_enabled
  tags                = each.value.tags

  ip_configuration {
    name                 = "bastion-ipconfig"
    subnet_id            = var.subnet_ids[each.value.subnet_key]
    public_ip_address_id = var.public_ip_ids[each.value.public_ip_key]
  }
}
