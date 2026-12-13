terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }

  backend "azurerm" {
    resource_group_name  = "testrg"
    storage_account_name = "spiderman12"
    container_name       = "terrastate-log"
    key                  = "sandbox_tfstatefile"
  }
}

provider "azurerm" {
  resource_provider_registrations = "extended"

  features {
    key_vault {
      purge_soft_delete_on_destroy    = true
      recover_soft_deleted_key_vaults = true
    }
  }
}
