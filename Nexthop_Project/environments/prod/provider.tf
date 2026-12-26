terraform {
  backend "azurerm" {
    resource_group_name  = "B18_G2_RG"
    storage_account_name = "b18g2groupstoragedec"
    container_name       = "test"
    key                  = "prod.terraform.tfstate"
  }

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "22ac5ea8-e995-4f98-99f4-96b8b650c3db"
  tenant_id       = "a88edbae-2469-462e-9b86-60cdabc70cf4"
}
