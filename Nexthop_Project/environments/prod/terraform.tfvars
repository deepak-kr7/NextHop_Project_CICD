# ===== Single Resource Group =====
rgs = {
  rg = { name = "rg-nexthop-prod", location = "canadacentral", tags = { env = "prod", project = "nexthop" } }
}

# ===== VNet =====
vnets = {
  vnet = { name = "vnet-nexthop-prod", location = "canadacentral", resource_group_name = "rg-nexthop-prod", address_space = ["10.2.0.0/16"], tags = { env = "prod", project = "nexthop" } }
}

# ===== Separate subnet per service =====
subnets = {
  frontend = { name = "snet-frontend", resource_group_name = "rg-nexthop-prod", virtual_network_name = "vnet-nexthop-prod", address_prefixes = ["10.2.1.0/24"], delegation = null }
  backend  = { name = "snet-backend", resource_group_name = "rg-nexthop-prod", virtual_network_name = "vnet-nexthop-prod", address_prefixes = ["10.2.2.0/24"], delegation = null }
  database = { name = "snet-database", resource_group_name = "rg-nexthop-prod", virtual_network_name = "vnet-nexthop-prod", address_prefixes = ["10.2.5.0/24"], delegation = null }
  postgres = { name = "snet-postgres", resource_group_name = "rg-nexthop-prod", virtual_network_name = "vnet-nexthop-prod", address_prefixes = ["10.2.3.0/24"], delegation = "Microsoft.DBforPostgreSQL/flexibleServers" }
  bastion  = { name = "AzureBastionSubnet", resource_group_name = "rg-nexthop-prod", virtual_network_name = "vnet-nexthop-prod", address_prefixes = ["10.2.4.0/26"], delegation = null }
}

# ===== NSG: allow 22 & 80 =====
nsgs = {
  frontend = {
    name                = "nsg-frontend-prod"
    location            = "canadacentral"
    resource_group_name = "rg-nexthop-prod"
    subnet_keys         = ["frontend"]
    tags                = { env = "prod", project = "nexthop" }
    rules = [
      { name = "Allow-SSH", priority = 100, direction = "Inbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "22", source_address_prefix = "*", destination_address_prefix = "*" },
      { name = "Allow-HTTP", priority = 110, direction = "Inbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "80", source_address_prefix = "*", destination_address_prefix = "*" },
    ]
  }
  backend = {
    name                = "nsg-backend-prod"
    location            = "canadacentral"
    resource_group_name = "rg-nexthop-prod"
    subnet_keys         = ["backend"]
    tags                = { env = "prod", project = "nexthop" }
    rules = [
      { name = "Allow-SSH", priority = 100, direction = "Inbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "22", source_address_prefix = "*", destination_address_prefix = "*" },
      { name = "Allow-HTTP", priority = 110, direction = "Inbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "80", source_address_prefix = "*", destination_address_prefix = "*" },
      { name = "Allow-Port-8000", priority = 120, direction = "Inbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "8000", source_address_prefix = "*", destination_address_prefix = "*" },
      { name = "Allow-Port-8002", priority = 130, direction = "Inbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "8002", source_address_prefix = "*", destination_address_prefix = "*" },
    ]
  }
  database = {
    name                = "nsg-database-prod"
    location            = "canadacentral"
    resource_group_name = "rg-nexthop-prod"
    subnet_keys         = ["database"]
    tags                = { env = "prod", project = "nexthop" }
    rules = [
      { name = "Allow-SSH", priority = 100, direction = "Inbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "22", source_address_prefix = "*", destination_address_prefix = "*" },
      { name = "Allow-HTTP", priority = 110, direction = "Inbound", access = "Allow", protocol = "Tcp", source_port_range = "*", destination_port_range = "80", source_address_prefix = "*", destination_address_prefix = "*" },
    ]
  }
}

# ===== Bastion =====
public_ips = {
  bastion    = { name = "pip-bastion-prod", location = "canadacentral", resource_group_name = "rg-nexthop-prod", allocation_method = "Static", sku = "Standard", tags = { env = "prod", project = "nexthop" } }
  lb         = { name = "pip-lb-prod", location = "canadacentral", resource_group_name = "rg-nexthop-prod", allocation_method = "Static", sku = "Standard", tags = { env = "prod", project = "nexthop" } }
  lb_backend = { name = "pip-lb-backend-prod", location = "canadacentral", resource_group_name = "rg-nexthop-prod", allocation_method = "Static", sku = "Standard", tags = { env = "prod", project = "nexthop" } }
}

bastions = {
  bastion = { name = "bas-nexthop-prod", location = "canadacentral", resource_group_name = "rg-nexthop-prod", subnet_key = "bastion", public_ip_key = "bastion", sku = "Standard", tunneling_enabled = true, ip_connect_enabled = true, tags = { env = "prod", project = "nexthop" } }
}

# ===== Key Vault (name globally unique, 3-24 chars) =====
key_vault = {
  name                       = "kv-nexthop-prod-b18g2"
  location                   = "canadacentral"
  resource_group_name        = "rg-nexthop-prod"
  sku_name                   = "standard"
  soft_delete_retention_days = 7
  purge_protection_enabled   = false
  rbac_authorization_enabled = false
  secret_permissions         = ["Get", "List", "Set", "Delete", "Purge", "Recover"]
  secret_names               = ["vm-admin-password", "pg-admin-password"]
  password_length            = 20
  tags                       = { env = "prod", project = "nexthop" }
}

vm_password_secret_name = "vm-admin-password"
pg_password_secret_name = "pg-admin-password"

# ===== VMs (D-series, no public IP) =====
vms = {
  frontend = {
    enabled             = true
    name                = "vm-frontend-prod"
    nic_name            = "nic-vm-frontend-prod"
    location            = "canadacentral"
    resource_group_name = "rg-nexthop-prod"
    subnet_key          = "frontend"
    size                = "Standard_F1ams_v7"
    admin_username      = "azureuser"
    custom_data         = <<-EOT
      #!/bin/bash
      apt-get update -y && apt-get install -y nginx
      systemctl enable --now nginx
    EOT
    os_disk_caching     = "ReadWrite"
    os_disk_type        = "Standard_LRS"
    image = {
      publisher = "Canonical"
      offer     = "ubuntu-24_04-lts"
      sku       = "server"
      version   = "latest"
    }
    tags = { env = "prod", project = "nexthop" }
  }
  backend = {
    enabled             = true
    name                = "vm-backend-prod"
    nic_name            = "nic-vm-backend-prod"
    location            = "canadacentral"
    resource_group_name = "rg-nexthop-prod"
    subnet_key          = "backend"
    size                = "Standard_D2s_v7"
    admin_username      = "azureuser"
    custom_data         = ""
    os_disk_caching     = "ReadWrite"
    os_disk_type        = "Standard_LRS"
    image = {
      publisher = "Canonical"
      offer     = "ubuntu-24_04-lts"
      sku       = "server"
      version   = "latest"
    }
    tags = { env = "prod", project = "nexthop" }
  }
  database = {
    enabled             = false
    name                = "vm-database-prod"
    nic_name            = "nic-vm-database-prod"
    location            = "canadacentral"
    resource_group_name = "rg-nexthop-prod"
    subnet_key          = "database"
    size                = "Standard_F1ams_v7"
    admin_username      = "azureuser"
    custom_data         = ""
    os_disk_caching     = "ReadWrite"
    os_disk_type        = "Standard_LRS"
    image = {
      publisher = "Canonical"
      offer     = "ubuntu-24_04-lts"
      sku       = "server"
      version   = "latest"
    }
    tags = { env = "prod", project = "nexthop" }
  }
}

# ===== PostgreSQL Flexible Server (private, password from Key Vault) =====
postgresql = {
  name                          = "pg-nexthop-prod-b18g2"
  location                      = "canadacentral"
  resource_group_name           = "rg-nexthop-prod"
  subnet_key                    = "postgres"
  vnet_key                      = "vnet"
  private_dns_zone_name         = "pg-nexthop-prod.private.postgres.database.azure.com"
  admin_username                = "pgadmin"
  version                       = "16"
  sku_name                      = "B_Standard_B1ms"
  storage_mb                    = 32768
  backup_retention_days         = 7
  public_network_access_enabled = false
  databases                     = ["appdb"]
  allowed_extensions            = "PGCRYPTO"
  tags                          = { env = "prod", project = "nexthop" }
}

# ===== Storage Account (final name = prefix + random 3 digits, e.g. stnexthopprod482) =====
storage_accounts = {
  sa1 = {
    name_prefix              = "stnexthopprod"
    resource_group_name      = "rg-nexthop-prod"
    location                 = "canadacentral"
    account_tier             = "Standard"
    account_replication_type = "LRS"
    tags                     = { env = "prod", project = "nexthop" }
  }
}

# ===== Load Balancer (port 80 -> frontend VM) =====
load_balancers = {
  frontend = {
    name                    = "lb-nexthop-prod"
    location                = "canadacentral"
    resource_group_name     = "rg-nexthop-prod"
    sku                     = "Standard"
    public_ip_key           = "lb"
    frontend_ip_config_name = "frontend-ip"
    backend_pool_name       = "frontend-pool"
    probe_name              = "http-probe-80"
    probe_protocol          = "Tcp"
    probe_port              = 80
    rule_name               = "http-rule-80"
    rule_protocol           = "Tcp"
    frontend_port           = 80
    backend_port            = 80
    nic_ip_config_name      = "internal"
    backend_vm_keys         = ["frontend"]
    extra_rules             = []
    tags                    = { env = "prod", project = "nexthop" }
  }
  backend = {
    name                    = "lb-backend-prod"
    location                = "canadacentral"
    resource_group_name     = "rg-nexthop-prod"
    sku                     = "Standard"
    public_ip_key           = "lb_backend"
    frontend_ip_config_name = "backend-ip"
    backend_pool_name       = "backend-pool"
    probe_name              = "http-probe-8000"
    probe_protocol          = "Tcp"
    probe_port              = 8000
    rule_name               = "http-rule-8000"
    rule_protocol           = "Tcp"
    frontend_port           = 8000
    backend_port            = 8000
    nic_ip_config_name      = "internal"
    backend_vm_keys         = ["backend"]
    extra_rules = [
      {
        name           = "http-rule-8002"
        protocol       = "Tcp"
        frontend_port  = 8002
        backend_port   = 8002
        probe_name     = "http-probe-8002"
        probe_protocol = "Tcp"
        probe_port     = 8002
      }
    ]
    tags = { env = "prod", project = "nexthop" }
  }
}
