variable "postgresql" {
  type = object({
    name                          = string
    location                      = string
    resource_group_name           = string
    subnet_key                    = string
    vnet_key                      = string
    private_dns_zone_name         = string
    admin_username                = string
    version                       = string
    sku_name                      = string
    storage_mb                    = number
    backup_retention_days         = number
    public_network_access_enabled = bool
    databases                     = list(string)
    allowed_extensions            = string
    tags                          = map(string)
  })
}

variable "subnet_id" {
  type = string
}

variable "virtual_network_id" {
  type = string
}

variable "admin_password" {
  description = "Read from Key Vault by parent"
  type        = string
  sensitive   = true
}
