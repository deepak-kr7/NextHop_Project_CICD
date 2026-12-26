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

variable "public_ip_ids" {
  type = map(string)
}

variable "nic_ids" {
  type = map(string)
}
