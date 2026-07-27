terraform {
  # ponytail: pin majors, let patch float. VERIFY current azurerm major at build
  # (provider moves fast — Andrew's "don't trust stale training" rule applies here).
  required_version = ">= 1.7.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100" # verify latest major before first apply
    }
  }

  # Remote state per solution+env so dev/qa/uat/prd never clobber each other and
  # there is no drift. Create the backing storage once, out of band, then uncomment.
  # backend "azurerm" {
  #   resource_group_name  = "con-tfstate-rg-e2"
  #   storage_account_name = "contfstatee2"
  #   container_name       = "tfstate"
  #   key                  = "connect-dev.tfstate"
  # }
}

provider "azurerm" {
  features {}
  # subscription_id pinned per solution via tfvars / CLI env — never hardcoded here.
  subscription_id = var.subscription_id
}
