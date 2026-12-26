output "lb_ids" {
  value = { for k, v in azurerm_lb.lb : k => v.id }
}
