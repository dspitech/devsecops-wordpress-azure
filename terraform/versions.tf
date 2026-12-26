terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.110"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }

  # Recommande des que le projet est stable : state distant chiffre (Azure Storage)
  # backend "azurerm" {
  #   resource_group_name  = "tfstate-rg"
  #   storage_account_name = "<compte_storage>"
  #   container_name       = "tfstate"
  #   key                  = "devsecops-wordpress.tfstate"
  # }
}

provider "azurerm" {
  features {}
}
