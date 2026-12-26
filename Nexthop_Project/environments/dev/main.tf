# ---------------- Resource Group ----------------
module "rg" {
  source = "../../modules/resource_group"
  rgs    = var.rgs
}

# ---------------- Networking ----------------
module "vnet" {
  source     = "../../modules/virtual_network"
  vnets      = var.vnets
  depends_on = [module.rg]
}

module "subnet" {
  source     = "../../modules/subnet"
  subnets    = var.subnets
  depends_on = [module.vnet]
}

module "nsg" {
  source     = "../../modules/nsg"
  nsgs       = var.nsgs
  subnet_ids = module.subnet.subnet_ids
  depends_on = [module.rg]
}

# ---------------- Bastion (only public IP in the setup) ----------------
module "public_ip" {
  source     = "../../modules/public_ip"
  public_ips = var.public_ips
  depends_on = [module.rg]
}

module "bastion" {
  source        = "../../modules/bastion"
  bastions      = var.bastions
  subnet_ids    = module.subnet.subnet_ids
  public_ip_ids = module.public_ip.public_ip_ids
}

# ---------------- Key Vault (generates & stores passwords) ----------------
module "key_vault" {
  source     = "../../modules/key_vault"
  key_vault  = var.key_vault
  depends_on = [module.rg]
}

# Read passwords back FROM Key Vault
data "azurerm_key_vault_secret" "vm_password" {
  name         = var.vm_password_secret_name
  key_vault_id = module.key_vault.key_vault_id
  depends_on   = [module.key_vault]
}

data "azurerm_key_vault_secret" "pg_password" {
  name         = var.pg_password_secret_name
  key_vault_id = module.key_vault.key_vault_id
  depends_on   = [module.key_vault]
}

# ---------------- VMs (frontend + backend, no public IP) ----------------
module "vm" {
  source         = "../../modules/linux_vm"
  vms            = var.vms
  subnet_ids     = module.subnet.subnet_ids
  admin_password = data.azurerm_key_vault_secret.vm_password.value
  depends_on     = [module.nsg]
}

# ---------------- PostgreSQL Flexible Server (private, password from Key Vault) ----------------
module "postgresql" {
  source             = "../../modules/postgresql"
  postgresql         = var.postgresql
  subnet_id          = module.subnet.subnet_ids[var.postgresql.subnet_key]
  virtual_network_id = module.vnet.vnet_ids[var.postgresql.vnet_key]
  admin_password     = data.azurerm_key_vault_secret.pg_password.value
  depends_on         = [module.rg]
}

# ---------------- Storage Account (random 3-digit suffix) ----------------
module "storage_account" {
  source           = "../../modules/storage_account"
  storage_accounts = var.storage_accounts
  depends_on       = [module.rg]
}

# ---------------- Load Balancer (exposes frontend VM on port 80) ----------------
module "load_balancer" {
  source         = "../../modules/load_balancer"
  load_balancers = var.load_balancers
  public_ip_ids  = module.public_ip.public_ip_ids
  nic_ids        = module.vm.nic_ids
  depends_on     = [module.rg]
}
