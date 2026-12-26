variable "key_vault" {
  type = object({
    name                       = string
    location                   = string
    resource_group_name        = string
    sku_name                   = string
    soft_delete_retention_days = number
    purge_protection_enabled   = bool
    rbac_authorization_enabled = bool
    secret_permissions         = list(string)
    secret_names               = list(string)
    password_length            = number
    tags                       = map(string)
  })
}
