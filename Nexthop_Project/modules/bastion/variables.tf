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

variable "subnet_ids" {
  type = map(string)
}

variable "public_ip_ids" {
  type = map(string)
}
