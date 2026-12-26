output "storage_account_names" {
  value = { for k, v in azurerm_storage_account.sa : k => v.name }
}
