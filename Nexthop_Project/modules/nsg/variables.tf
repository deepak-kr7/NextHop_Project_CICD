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

variable "subnet_ids" {
  type = map(string)
}
