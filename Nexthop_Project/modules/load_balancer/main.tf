resource "azurerm_lb" "lb" {
  for_each            = var.load_balancers
  name                = each.value.name
  location            = each.value.location
  resource_group_name = each.value.resource_group_name
  sku                 = each.value.sku
  tags                = each.value.tags

  frontend_ip_configuration {
    name                 = each.value.frontend_ip_config_name
    public_ip_address_id = var.public_ip_ids[each.value.public_ip_key]
  }
}

resource "azurerm_lb_backend_address_pool" "pool" {
  for_each        = var.load_balancers
  loadbalancer_id = azurerm_lb.lb[each.key].id
  name            = each.value.backend_pool_name
}

resource "azurerm_lb_probe" "probe" {
  for_each        = var.load_balancers
  loadbalancer_id = azurerm_lb.lb[each.key].id
  name            = each.value.probe_name
  protocol        = each.value.probe_protocol
  port            = each.value.probe_port
}

resource "azurerm_lb_rule" "rule" {
  for_each                       = var.load_balancers
  loadbalancer_id                = azurerm_lb.lb[each.key].id
  name                           = each.value.rule_name
  protocol                       = each.value.rule_protocol
  frontend_port                  = each.value.frontend_port
  backend_port                   = each.value.backend_port
  frontend_ip_configuration_name = each.value.frontend_ip_config_name
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.pool[each.key].id]
  probe_id                       = azurerm_lb_probe.probe[each.key].id
}

locals {
  nic_associations = merge([
    for lk, lv in var.load_balancers : {
      for vk in lv.backend_vm_keys : "${lk}-${vk}" => {
        lb_key                = lk
        vm_key                = vk
        ip_configuration_name = lv.nic_ip_config_name
      }
    }
  ]...)

  extra_rules = merge([
    for lk, lv in var.load_balancers : {
      for r in lv.extra_rules : "${lk}-${r.name}" => merge(r, {
        lb_key                  = lk
        frontend_ip_config_name = lv.frontend_ip_config_name
      })
    }
  ]...)
}

resource "azurerm_lb_probe" "extra_probe" {
  for_each        = local.extra_rules
  loadbalancer_id = azurerm_lb.lb[each.value.lb_key].id
  name            = each.value.probe_name
  protocol        = each.value.probe_protocol
  port            = each.value.probe_port
}

resource "azurerm_lb_rule" "extra_rule" {
  for_each                       = local.extra_rules
  loadbalancer_id                = azurerm_lb.lb[each.value.lb_key].id
  name                           = each.value.name
  protocol                       = each.value.protocol
  frontend_port                  = each.value.frontend_port
  backend_port                   = each.value.backend_port
  frontend_ip_configuration_name = each.value.frontend_ip_config_name
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.pool[each.value.lb_key].id]
  probe_id                       = azurerm_lb_probe.extra_probe[each.key].id
}

resource "azurerm_network_interface_backend_address_pool_association" "assoc" {
  for_each                = local.nic_associations
  network_interface_id    = var.nic_ids[each.value.vm_key]
  ip_configuration_name   = each.value.ip_configuration_name
  backend_address_pool_id = azurerm_lb_backend_address_pool.pool[each.value.lb_key].id
}
