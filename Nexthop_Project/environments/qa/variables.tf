variable "rgs" {
  type = map(object({
    name     = string
    location = string
    tags     = map(string)
  }))
}

variable "vnets" {
  type = map(object({
    name                = string
    location            = string
    resource_group_name = string
    address_space       = list(string)
    tags                = map(string)
  }))
}

variable "subnets" {
  type = map(object({
    name                 = string
    resource_group_name  = string
    virtual_network_name = string
    address_prefixes     = list(string)
    delegation           = string # null for no delegation
  }))
}

variable "nsgs" {
  type = map(object({
    name                = string
    location            = string
    resource_group_name = string
    subnet_keys         = list(string)
    tags                = map(string)
    rules = list(object({
      name                       = string
      priority                   = number
      direction                  = string
      access                     = string
      protocol                   = string
      source_port_range          = string
      destination_port_range     = string
      source_address_prefix      = string
      destination_address_prefix = string
    }))
  }))
}

variable "public_ips" {
  type = map(object({
    name                = string
    location            = string
    resource_group_name = string
    allocation_method   = string
    sku                 = string
    tags                = map(string)
  }))
}

variable "bastions" {
  type = map(object({
    name                = string
    location            = string
    resource_group_name = string
    subnet_key          = string
    public_ip_key       = string
    sku                 = string
    tunneling_enabled   = bool
    ip_connect_enabled  = bool
    tags                = map(string)
  }))
}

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

variable "vm_password_secret_name" {
  type = string
}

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

variable "pg_password_secret_name" {
  type = string
}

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

variable "load_balancers" {
  type = map(object({
    name                    = string
    location                = string
    resource_group_name     = string
    sku                     = string
    public_ip_key           = string
    frontend_ip_config_name = string
    backend_pool_name       = string
    probe_name              = string
    probe_protocol          = string
    probe_port              = number
    rule_name               = string
    rule_protocol           = string
    frontend_port           = number
    backend_port            = number
    nic_ip_config_name      = string
    backend_vm_keys         = list(string)
    extra_rules = list(object({
      name           = string
      protocol       = string
      frontend_port  = number
      backend_port   = number
      probe_name     = string
      probe_protocol = string
      probe_port     = number
    }))
    tags = map(string)
  }))
}
