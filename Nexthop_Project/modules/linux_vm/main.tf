locals {
  enabled_vms = { for k, v in var.vms : k => v if v.enabled }
}

resource "azurerm_network_interface" "nic" {
  for_each            = local.enabled_vms
  name                = each.value.nic_name
  location            = each.value.location
  resource_group_name = each.value.resource_group_name
  tags                = each.value.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.subnet_ids[each.value.subnet_key]
    private_ip_address_allocation = "Dynamic"
    # No public IP - access only via Azure Bastion
  }
}

resource "azurerm_linux_virtual_machine" "vm" {
  for_each                        = local.enabled_vms
  name                            = each.value.name
  location                        = each.value.location
  resource_group_name             = each.value.resource_group_name
  size                            = each.value.size
  admin_username                  = each.value.admin_username
  admin_password                  = var.admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.nic[each.key].id]
  custom_data                     = each.value.custom_data == "" ? null : base64encode(each.value.custom_data)
  tags                            = each.value.tags

  os_disk {
    caching              = each.value.os_disk_caching
    storage_account_type = each.value.os_disk_type
  }

  source_image_reference {
    publisher = each.value.image.publisher
    offer     = each.value.image.offer
    sku       = each.value.image.sku
    version   = each.value.image.version
  }
}
