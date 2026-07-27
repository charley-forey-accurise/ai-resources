# Connect infrastructure — SKELETON. Encodes naming (doc 11), tags, and the
# network/compute/identity shape (doc 09). Structural resources are written out;
# volatile ones (Foundry model deployments, Postgres Flexible Server, private-DNS
# specifics) are marked VERIFY and kept minimal on purpose — confirm against
# current azurerm + Azure via MCP/MS Learn before the first real apply.

locals {
  # <biz>-<purpose>-<type>-<region>-<env>  (doc 11)
  prefix = "${var.solution}-app-${var.region_short}-${var.env}"
  tags = {
    "cost center" = var.cost_center
    environment   = var.env
    owner         = var.owner
    "managed-by"  = "terraform"
  }
}

# ---------- Resource groups ----------
resource "azurerm_resource_group" "net" {
  name     = "${var.solution}-net-rg-${var.region_short}-${var.env}"
  location = var.location
  tags     = local.tags
}
resource "azurerm_resource_group" "app" {
  name     = "${var.solution}-app-rg-${var.region_short}-${var.env}"
  location = var.location
  tags     = local.tags
}
resource "azurerm_resource_group" "ai" {
  name     = "${var.solution}-ai-rg-${var.region_short}-${var.env}"
  location = var.location
  tags     = local.tags
}

# ---------- Network (doc 09) ----------
resource "azurerm_virtual_network" "vnet" {
  name                = "${var.solution}-vnet-${var.region_short}-${var.env}"
  location            = var.location
  resource_group_name = azurerm_resource_group.net.name
  address_space       = [var.vnet_cidr]
  tags                = local.tags
}

resource "azurerm_subnet" "ingress" {
  name                 = "snet-ingress"
  resource_group_name  = azurerm_resource_group.net.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = [var.subnet_cidrs.ingress]
}

resource "azurerm_subnet" "app" {
  name                 = "snet-app"
  resource_group_name  = azurerm_resource_group.net.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = [var.subnet_cidrs.app]
}

resource "azurerm_subnet" "data" {
  name                 = "snet-data"
  resource_group_name  = azurerm_resource_group.net.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = [var.subnet_cidrs.data]
  # delegated to PostgreSQL Flexible Server — VERIFY delegation name in provider
  delegation {
    name = "pg-flex"
    service_delegation {
      name = "Microsoft.DBforPostgreSQL/flexibleServers"
    }
  }
}

resource "azurerm_subnet" "pe" {
  name                              = "snet-pe"
  resource_group_name               = azurerm_resource_group.net.name
  virtual_network_name              = azurerm_virtual_network.vnet.name
  address_prefixes                  = [var.subnet_cidrs.pe]
  private_endpoint_network_policies = "Disabled"
}

# Default-deny NSG on the app subnet; open only what doc 09's flow matrix allows.
resource "azurerm_network_security_group" "app" {
  name                = "${var.solution}-app-nsg-${var.region_short}-${var.env}"
  location            = var.location
  resource_group_name = azurerm_resource_group.net.name
  tags                = local.tags

  security_rule {
    name                       = "allow-appgw-8080"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "8080"
    source_address_prefix      = var.subnet_cidrs.ingress
    destination_address_prefix = var.subnet_cidrs.app
  }
  security_rule {
    name                       = "deny-all-inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}
resource "azurerm_subnet_network_security_group_association" "app" {
  subnet_id                 = azurerm_subnet.app.id
  network_security_group_id = azurerm_network_security_group.app.id
}

# NAT gateway for stable egress (Graph, Syncify, Procore, ACC) — VERIFY: attach
# public IP + associate to app subnet.
# resource "azurerm_nat_gateway" "egress" { ... }

# ---------- Compute: VM, no public IP, system-assigned MI (doc 09/10) ----------
resource "azurerm_network_interface" "vm" {
  name                = "${local.prefix}-nic-01"
  location            = var.location
  resource_group_name = azurerm_resource_group.app.name
  tags                = local.tags
  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.app.id
    private_ip_address_allocation = "Dynamic"
    # NO public_ip_address_id — private only (doc 09).
  }
}

resource "azurerm_linux_virtual_machine" "vm" {
  name                  = "${local.prefix}-vm-01"
  location              = var.location
  resource_group_name   = azurerm_resource_group.app.name
  size                  = var.vm_size # arm64 — VERIFY E2 availability/quota
  admin_username        = var.admin_username
  network_interface_ids = [azurerm_network_interface.vm.id]
  tags                  = local.tags

  identity { type = "SystemAssigned" } # passwordless to KV/Foundry/Storage (doc 10)

  os_disk {
    name                 = "${local.prefix}-osdisk-01"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = 64
  }

  # VERIFY current arm64 Ubuntu LTS image reference for E2.
  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server-arm64"
    version   = "latest"
  }

  admin_ssh_key {
    username   = var.admin_username
    public_key = "REPLACE-with-ssh-public-key-or-source-from-kv"
  }
}

# Data disk kept separate from OS disk (survives VM reprovision) — doc 02.
resource "azurerm_managed_disk" "data" {
  name                 = "${local.prefix}-datadisk-01"
  location             = var.location
  resource_group_name  = azurerm_resource_group.app.name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = 128
  tags                 = local.tags
}
resource "azurerm_virtual_machine_data_disk_attachment" "data" {
  managed_disk_id    = azurerm_managed_disk.data.id
  virtual_machine_id = azurerm_linux_virtual_machine.vm.id
  lun                = 0
  caching            = "ReadWrite"
}

# ---------- Key Vault + storage (doc 03/10) ----------
data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "kv" {
  name                      = "${var.solution}-kv-${var.region_short}-${var.env}"
  location                  = var.location
  resource_group_name       = azurerm_resource_group.ai.name
  tenant_id                 = data.azurerm_client_config.current.tenant_id
  sku_name                  = "standard"
  enable_rbac_authorization = true # RBAC, not access policies
  tags                      = local.tags
}
resource "azurerm_role_assignment" "vm_kv" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_linux_virtual_machine.vm.identity[0].principal_id
}

resource "azurerm_storage_account" "st" {
  name                     = "${var.solution}stg${var.region_short}${var.env}01" # <=24, no dashes
  location                 = var.location
  resource_group_name      = azurerm_resource_group.ai.name
  account_tier             = "Standard"
  account_replication_type = "LRS"
  tags                     = local.tags
}
resource "azurerm_role_assignment" "vm_blob" {
  scope                = azurerm_storage_account.st.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_linux_virtual_machine.vm.identity[0].principal_id
}

# ---------- AI services (doc 08) — STUBS: verify kind/SKU + model deployments ----------
# Foundry / Azure OpenAI, Speech, Document Intelligence, (AI Search). Represented
# minimally; model deployments (gpt-4o, gpt-4.1, gpt-4o-mini, text-embedding-3-large)
# are added as azurerm_cognitive_deployment once the account kind/API is confirmed.
#
# resource "azurerm_cognitive_account" "foundry" {
#   name = "${var.solution}-aif-${var.region_short}-np"  # shared non-prod (doc 01/08)
#   kind = "AIServices"                                   # VERIFY: OpenAI vs AIServices
#   sku_name = "S0"
#   custom_subdomain_name = "${var.solution}-aif-${var.region_short}-np"
#   ...
# }
# + azurerm_cognitive_deployment per model, azurerm_private_endpoint per service in snet-pe,
#   azurerm_role_assignment "Cognitive Services User" for the VM MI.

# ---------- Data: PostgreSQL Flexible Server in snet-data (doc 09) — STUB ----------
# resource "azurerm_postgresql_flexible_server" "pg" {
#   name = "${var.solution}-pg-${var.region_short}-${var.env}"
#   version = "16"
#   delegated_subnet_id = azurerm_subnet.data.id
#   private_dns_zone_id = <zone>
#   ...  # enable pgvector via azurerm_postgresql_flexible_server_configuration
# }
