variable "vms" {
  type = map(object({
    enabled             = bool
    name                = string
    nic_name            = string
    location            = string
    resource_group_name = string
    subnet_key          = string
    size                = string
    admin_username      = string
    custom_data         = string
    os_disk_caching     = string
    os_disk_type        = string
    image = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })
    tags = map(string)
  }))
}

variable "subnet_ids" {
  type = map(string)
}

variable "admin_password" {
  description = "VM admin password (read from Key Vault by parent)"
  type        = string
  sensitive   = true
}
