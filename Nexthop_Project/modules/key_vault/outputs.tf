output "key_vault_id" {
  value = azurerm_key_vault.kv.id
}

# Secret names (after creation) - used by parent to read secrets back from Key Vault
output "secret_names" {
  value = { for k, v in azurerm_key_vault_secret.secret : k => v.name }
}
