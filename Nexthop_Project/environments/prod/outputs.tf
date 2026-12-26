output "vm_private_ips" {
  value = module.vm.private_ips
}

output "key_vault_id" {
  value = module.key_vault.key_vault_id
}

output "postgresql_fqdn" {
  value = module.postgresql.fqdn
}

output "storage_account_names" {
  value = module.storage_account.storage_account_names
}

output "lb_public_ips" {
  value = {
    frontend = try(module.public_ip.public_ip_addresses["lb"], null)
    backend  = try(module.public_ip.public_ip_addresses["lb_backend"], null)
  }
}
