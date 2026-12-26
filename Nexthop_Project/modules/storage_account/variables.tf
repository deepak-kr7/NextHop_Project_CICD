variable "storage_accounts" {
  type = map(object({
    name_prefix              = string # lowercase letters/numbers only, max 21 chars
    resource_group_name      = string
    location                 = string
    account_tier             = string
    account_replication_type = string
    tags                     = map(string)
  }))
}
