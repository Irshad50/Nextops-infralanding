# Replace with your actual SSH public key (e.g. contents of ~/.ssh/id_ed25519.pub) or pass via TF_VAR_admin_ssh_public_key
admin_ssh_public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIReplaceWithYourActualPublicKey nextops-sandbox-admin"

rgs = {
  rg1 = {
    rg_name     = "rg-nextops-sandbox-ci-01"
    rg_location = "Central India"
    tags = {
      environment = "sandbox"
      application = "nextops"
      managed_by  = "terraform"
    }
  }
}

vnets = {
  vnet1 = {
    vnet_name           = "vnet-nextops-sandbox-ci-01"
    location            = "Central India"
    resource_group_name = "rg-nextops-sandbox-ci-01"
    address_space       = ["10.20.0.0/16"]
    tags = {
      environment = "sandbox"
      application = "nextops"
    }
  }
}

subnets = {
  bastion = {
    subnet_name          = "AzureBastionSubnet"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    address_prefixes     = ["10.20.0.0/26"]
  }
  frontend = {
    subnet_name          = "snet-frontend-nextops-sandbox-ci-01"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    address_prefixes     = ["10.20.1.0/24"]
  }
  backend = {
    subnet_name          = "snet-backend-nextops-sandbox-ci-01"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    address_prefixes     = ["10.20.2.0/24"]
    service_endpoints    = ["Microsoft.KeyVault"]
  }
  database = {
    subnet_name          = "snet-database-nextops-sandbox-ci-01"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    address_prefixes     = ["10.20.3.0/24"]
  }
  agent = {
    subnet_name          = "snet-agent-nextops-sandbox-ci-01"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    address_prefixes     = ["10.20.4.0/24"]
    service_endpoints    = ["Microsoft.KeyVault"]
  }
}

nsgs = {
  frontend = {
    nsg_name             = "nsg-frontend-nextops-sandbox-ci-01"
    location             = "Central India"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    subnet_name          = "snet-frontend-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    security_rules = [
      {
        name                       = "Deny-Unnecessary-From-Backend"
        priority                   = 100
        direction                  = "Inbound"
        access                     = "Deny"
        protocol                   = "*"
        destination_port_range     = "*"
        source_address_prefix      = "10.20.2.0/24"
        destination_address_prefix = "10.20.1.0/24"
      },
      {
        name                       = "Allow-HTTPS-From-Approved-Private-Network"
        priority                   = 110
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "443"
        source_address_prefix      = "10.20.0.0/16"
        destination_address_prefix = "10.20.1.0/24"
      },
      {
        name                       = "Allow-HTTP-From-Approved-Private-Network"
        priority                   = 120
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "80"
        source_address_prefix      = "10.20.0.0/16"
        destination_address_prefix = "10.20.1.0/24"
      },
      {
        name                       = "Allow-SSH-From-Bastion"
        priority                   = 130
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "22"
        source_address_prefix      = "10.20.0.0/26"
        destination_address_prefix = "10.20.1.0/24"
      },
      {
        name                       = "Allow-SSH-From-Agent"
        priority                   = 140
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "22"
        source_address_prefix      = "10.20.4.0/24"
        destination_address_prefix = "10.20.1.0/24"
      },
      {
        name                       = "Deny-All-Inbound"
        priority                   = 4096
        direction                  = "Inbound"
        access                     = "Deny"
        protocol                   = "*"
        destination_port_range     = "*"
        source_address_prefix      = "*"
        destination_address_prefix = "*"
      }
    ]
  }

  backend = {
    nsg_name             = "nsg-backend-nextops-sandbox-ci-01"
    location             = "Central India"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    subnet_name          = "snet-backend-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    security_rules = [
      {
        name                       = "Allow-API-3000-From-Frontend"
        priority                   = 100
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "3000"
        source_address_prefix      = "10.20.1.0/24"
        destination_address_prefix = "10.20.2.0/24"
      },
      {
        name                       = "Allow-SSH-From-Bastion"
        priority                   = 110
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "22"
        source_address_prefix      = "10.20.0.0/26"
        destination_address_prefix = "10.20.2.0/24"
      },
      {
        name                       = "Allow-SSH-From-Agent"
        priority                   = 120
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "22"
        source_address_prefix      = "10.20.4.0/24"
        destination_address_prefix = "10.20.2.0/24"
      },
      {
        name                       = "Deny-All-Inbound"
        priority                   = 4096
        direction                  = "Inbound"
        access                     = "Deny"
        protocol                   = "*"
        destination_port_range     = "*"
        source_address_prefix      = "*"
        destination_address_prefix = "*"
      }
    ]
  }

  database = {
    nsg_name             = "nsg-database-nextops-sandbox-ci-01"
    location             = "Central India"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    subnet_name          = "snet-database-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    security_rules = [
      {
        name                       = "Allow-PostgreSQL-From-Backend"
        priority                   = 100
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "5432"
        source_address_prefix      = "10.20.2.0/24"
        destination_address_prefix = "10.20.3.0/24"
      },
      {
        name                       = "Allow-PostgreSQL-Migration-From-Agent"
        priority                   = 110
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "5432"
        source_address_prefix      = "10.20.4.0/24"
        destination_address_prefix = "10.20.3.0/24"
      },
      {
        name                       = "Allow-SSH-From-Bastion"
        priority                   = 120
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "22"
        source_address_prefix      = "10.20.0.0/26"
        destination_address_prefix = "10.20.3.0/24"
      },
      {
        name                       = "Allow-SSH-From-Agent"
        priority                   = 130
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "22"
        source_address_prefix      = "10.20.4.0/24"
        destination_address_prefix = "10.20.3.0/24"
      },
      {
        name                       = "Deny-All-Inbound"
        priority                   = 4096
        direction                  = "Inbound"
        access                     = "Deny"
        protocol                   = "*"
        destination_port_range     = "*"
        source_address_prefix      = "*"
        destination_address_prefix = "*"
      }
    ]
  }

  agent = {
    nsg_name             = "nsg-agent-nextops-sandbox-ci-01"
    location             = "Central India"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    subnet_name          = "snet-agent-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    security_rules = [
      {
        name                       = "Allow-SSH-From-Bastion"
        priority                   = 100
        direction                  = "Inbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "22"
        source_address_prefix      = "10.20.0.0/26"
        destination_address_prefix = "10.20.4.0/24"
      },
      {
        name                       = "Deny-All-Inbound"
        priority                   = 4096
        direction                  = "Inbound"
        access                     = "Deny"
        protocol                   = "*"
        destination_port_range     = "*"
        source_address_prefix      = "*"
        destination_address_prefix = "*"
      },
      {
        name                       = "Allow-Outbound-HTTPS-AzureDevOps"
        priority                   = 100
        direction                  = "Outbound"
        access                     = "Allow"
        protocol                   = "Tcp"
        destination_port_range     = "443"
        source_address_prefix      = "10.20.4.0/24"
        destination_address_prefix = "Internet"
      }
    ]
  }
}

virtual_machines = {
  frontend = {
    vm_name              = "frontend-vm-nextops-sandbox-ci-01"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    location             = "Central India"
    vm_size              = "Standard_B2s"
    admin_username       = "adminuser"
    subnet_name          = "snet-frontend-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    nic_name             = "nic-frontend-vm-nextops-sandbox-ci-01"
    private_ip_address   = "10.20.1.4"
    tags = {
      environment = "sandbox"
      tier        = "frontend"
    }
  }
  backend = {
    vm_name              = "backend-vm-nextops-sandbox-ci-01"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    location             = "Central India"
    vm_size              = "Standard_B2s"
    admin_username       = "adminuser"
    subnet_name          = "snet-backend-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    nic_name             = "nic-backend-vm-nextops-sandbox-ci-01"
    private_ip_address   = "10.20.2.4"
    tags = {
      environment = "sandbox"
      tier        = "backend"
    }
  }
  database = {
    vm_name              = "database-vm-nextops-sandbox-ci-01"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    location             = "Central India"
    vm_size              = "Standard_B2s"
    admin_username       = "adminuser"
    subnet_name          = "snet-database-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    nic_name             = "nic-database-vm-nextops-sandbox-ci-01"
    private_ip_address   = "10.20.3.4"
    tags = {
      environment = "sandbox"
      tier        = "database"
    }
  }
  agent = {
    vm_name              = "agent-vm-nextops-sandbox-ci-01"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    location             = "Central India"
    vm_size              = "Standard_B2s"
    admin_username       = "adminuser"
    subnet_name          = "snet-agent-nextops-sandbox-ci-01"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    nic_name             = "nic-agent-vm-nextops-sandbox-ci-01"
    private_ip_address   = "10.20.4.4"
    tags = {
      environment = "sandbox"
      tier        = "agent"
    }
  }
}

bastion_hosts = {
  bastion1 = {
    name                 = "bas-nextops-sandbox-ci-01"
    location             = "Central India"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    subnet_name          = "AzureBastionSubnet"
    virtual_network_name = "vnet-nextops-sandbox-ci-01"
    sku                  = "Premium"
    tunneling_enabled    = true
    tags = {
      environment = "sandbox"
      access_mode = "private-only"
    }
  }
}

key_vaults = {
  kv1 = {
    name                       = "kv-nextops-sbx-ci-01" # Globally unique (3-24 chars)
    location                   = "Central India"
    resource_group_name        = "rg-nextops-sandbox-ci-01"
    virtual_network_name       = "vnet-nextops-sandbox-ci-01"
    backend_subnet_name        = "snet-backend-nextops-sandbox-ci-01"
    agent_subnet_name          = "snet-agent-nextops-sandbox-ci-01"
    sku_name                   = "standard"
    rbac_authorization_enabled = true
    soft_delete_retention_days = 7
    purge_protection_enabled   = false
    default_action             = "Deny"
    bypass                     = "AzureServices"
    tags = {
      environment = "sandbox"
      application = "nextops"
    }
  }
}

log_analytics_workspaces = {
  law1 = {
    name                = "log-nextops-sandbox-ci-01"
    location            = "Central India"
    resource_group_name = "rg-nextops-sandbox-ci-01"
    retention_in_days   = 30
    tags = {
      environment = "sandbox"
      application = "nextops"
    }
  }
}

role_assignments = {
  backend_kv_secrets_user = {
    key_vault_name       = "kv-nextops-sbx-ci-01"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    vm_name              = "backend-vm-nextops-sandbox-ci-01"
    role_definition_name = "Key Vault Secrets User"
  }
  agent_kv_secrets_user = {
    key_vault_name       = "kv-nextops-sbx-ci-01"
    resource_group_name  = "rg-nextops-sandbox-ci-01"
    vm_name              = "agent-vm-nextops-sandbox-ci-01"
    role_definition_name = "Key Vault Secrets User"
  }
}
