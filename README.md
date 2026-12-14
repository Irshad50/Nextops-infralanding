# NextOps — Azure Private 3-Tier Application Infrastructure (Terraform + Azure DevOps)

Enterprise-grade **Infrastructure as Code (IaC)** and **CI/CD** repository for the **NextOps** 3-Tier Private Application on Microsoft Azure, built using **Terraform Parent & Child Modules** and **Azure DevOps Pipelines**.

---

## Core Architecture & Security Principles

| Component | Technology / Design |
|---|---|
| **Frontend Tier** | React + Nginx on Private Linux VM (`10.20.1.4`) |
| **Backend Tier** | Node.js + PM2 on Private Linux VM (`10.20.2.4`) |
| **Database Tier** | PostgreSQL on Private Linux VM (`10.20.3.4`) |
| **CI/CD Deployment Agent** | Private Self-Hosted Azure DevOps Agent VM (`10.20.4.4`) |
| **Administration** | **Private-Only Azure Bastion** (`Premium` SKU, tunneling enabled, no Public IP) |
| **Secrets & Identity** | **Azure Key Vault** (Azure RBAC, `default_action = "Deny"`, VNet Service Endpoints) + **System-Assigned Managed Identity** |
| **Network Policy** | **Strict Zero Public IP** on all VMs and Bastion; micro-segmented subnet NSGs with explicit `Deny-All-Inbound` |
| **Authentication** | **SSH Key-only** (`disable_password_authentication = true`; zero VM passwords) |
| **Observability** | Azure Log Analytics Workspace (`azurerm_log_analytics_workspace`) |
| **IaC & Pipelines** | Modular Terraform (`azurerm ~> 5.0`) + 4-stage Azure DevOps YAML pipeline |

---

## 1. High-Level Design (HLD)

```mermaid
flowchart LR
    Dev["Developers"] -->|"Push Code & IaC"| Repos["Azure Repos / GitHub"]
    Repos -->|"Trigger Pipeline"| AzDO["Azure DevOps Pipelines"]
    AzDO -->|"Outbound HTTPS :443 Poll"| AgentVM["Private Agent VM (10.20.4.4)"]

    Admin["Authorized Administrator"] -->|"Private VPN / ExpressRoute"| Bastion["Azure Bastion Premium (Private-Only)"]
    Bastion -->|"SSH :22"| FE["Frontend VM (10.20.1.4 - Nginx + React)"]
    Bastion -->|"SSH :22"| BE["Backend VM (10.20.2.4 - Node.js + PM2)"]
    Bastion -->|"SSH :22"| DB["Database VM (10.20.3.4 - PostgreSQL)"]
    Bastion -->|"SSH :22"| AgentVM

    subgraph VNet["NextOps VNet - 10.20.0.0/16"]
        Bastion
        AgentVM
        FE -->|"HTTP API Proxy :3000"| BE
        BE -->|"PostgreSQL :5432"| DB
    end

    AgentVM -->|"Terraform Apply & SSH Deploy"| VNet
    AgentVM -->|"DB Migrations :5432"| DB
    BE -->|"Managed Identity - Read Secrets"| KV["Azure Key Vault (RBAC + Deny ACL)"]
    AgentVM -->|"Managed Identity - Fetch Migration Secrets"| KV
    VNet -->|"Logs & Metrics"| LAW["Log Analytics Workspace"]
    AzDO -.->|"Remote State"| TFState["Azure Storage Backend"]
```

### How It Works
1. Infrastructure is maintained as modular Terraform code across isolated environments (`dev`, `sandbox`, `prod`).
2. Azure DevOps runs `Init & Validate`, `Plan`, `Manual Approval`, and `Apply` using a private self-hosted agent (`nextops-agents`).
3. **No resource in the workload VNet has a Public IP**. Administrators connect via Private VPN / ExpressRoute through Private-Only Azure Bastion.
4. Frontend (`Nginx`) serves the React app and proxies `/api` requests privately to Backend (`Node.js` on port `3000`).
5. Backend (`Node.js`) authenticates to Azure Key Vault using its **System-Assigned Managed Identity** and connects privately to PostgreSQL on port `5432`.

---

## 2. Low-Level Design (LLD)

### 2.1 Network Topology & Subnet Allocation

```mermaid
flowchart TD
    VNet["NextOps VNet - 10.20.0.0/16"]

    VNet --> S0["AzureBastionSubnet - 10.20.0.0/26"]
    VNet --> S1["snet-frontend - 10.20.1.0/24"]
    VNet --> S2["snet-backend - 10.20.2.0/24 (Service Endpoint: Microsoft.KeyVault)"]
    VNet --> S3["snet-database - 10.20.3.0/24"]
    VNet --> S4["snet-agent - 10.20.4.0/24 (Service Endpoint: Microsoft.KeyVault)"]

    S0 --> B["bas-nextops-env-ci-01 (Premium Private-Only)"]
    S1 --> V1["frontend-vm (10.20.1.4)"]
    S2 --> V2["backend-vm (10.20.2.4)"]
    S3 --> V3["database-vm (10.20.3.4)"]
    S4 --> V4["agent-vm (10.20.4.4)"]
```

| Tier | Subnet Name | CIDR | Private IP | OS / Software |
|---|---|---|---|---|
| **Management** | `AzureBastionSubnet` | `10.20.0.0/26` | Managed by Azure | Azure Bastion Premium (Private-Only, Tunneling Enabled) |
| **Frontend** | `snet-frontend-nextops-<env>-ci-01` | `10.20.1.0/24` | `10.20.1.4` | Ubuntu 22.04 LTS — Nginx + React (`:80/:443`) |
| **Backend** | `snet-backend-nextops-<env>-ci-01` | `10.20.2.0/24` | `10.20.2.4` | Ubuntu 22.04 LTS — Node.js + PM2 (`:3000`) |
| **Database** | `snet-database-nextops-<env>-ci-01` | `10.20.3.0/24` | `10.20.3.4` | Ubuntu 22.04 LTS — PostgreSQL (`:5432`) |
| **DevOps Agent** | `snet-agent-nextops-<env>-ci-01` | `10.20.4.0/24` | `10.20.4.4` | Ubuntu 22.04 LTS — Self-Hosted Azure DevOps Agent |

---

### 2.2 Network Security Group (NSG) Rules

All workload subnets attach dedicated NSGs with explicit `Deny-All-Inbound` at priority `4096`:

| NSG | Priority | Direction | Action | Source | Destination | Port |
|---|---|---|---|---|---|---|
| **Frontend NSG** | `100` | Inbound | **Deny** | Backend (`10.20.2.0/24`) | Frontend (`10.20.1.0/24`) | `*` |
| **Frontend NSG** | `110` | Inbound | Allow | Private Network (`10.20.0.0/16`) | Frontend (`10.20.1.0/24`) | `443` |
| **Frontend NSG** | `120` | Inbound | Allow | Private Network (`10.20.0.0/16`) | Frontend (`10.20.1.0/24`) | `80` |
| **Frontend NSG** | `130` | Inbound | Allow | Bastion (`10.20.0.0/26`) | Frontend (`10.20.1.0/24`) | `22` |
| **Frontend NSG** | `140` | Inbound | Allow | Agent (`10.20.4.0/24`) | Frontend (`10.20.1.0/24`) | `22` |
| **Backend NSG** | `100` | Inbound | Allow | Frontend (`10.20.1.0/24`) | Backend (`10.20.2.0/24`) | `3000` |
| **Backend NSG** | `110` | Inbound | Allow | Bastion (`10.20.0.0/26`) | Backend (`10.20.2.0/24`) | `22` |
| **Backend NSG** | `120` | Inbound | Allow | Agent (`10.20.4.0/24`) | Backend (`10.20.2.0/24`) | `22` |
| **Database NSG** | `100` | Inbound | Allow | Backend (`10.20.2.0/24`) | Database (`10.20.3.0/24`) | `5432` |
| **Database NSG** | `110` | Inbound | Allow | Agent (`10.20.4.0/24`) | Database (`10.20.3.0/24`) | `5432` |
| **Database NSG** | `120` | Inbound | Allow | Bastion (`10.20.0.0/26`) | Database (`10.20.3.0/24`) | `22` |
| **Database NSG** | `130` | Inbound | Allow | Agent (`10.20.4.0/24`) | Database (`10.20.3.0/24`) | `22` |
| **Agent NSG** | `100` | Inbound | Allow | Bastion (`10.20.0.0/26`) | Agent (`10.20.4.0/24`) | `22` |
| **Agent NSG** | `100` | Outbound | Allow | Agent (`10.20.4.0/24`) | `Internet` (Azure DevOps) | `443` |
| **All 4 NSGs** | `4096` | Inbound | **Deny** | `*` | `*` | `*` |

---

### 2.3 Key Vault & Managed Identity Flow

```mermaid
sequenceDiagram
    participant BE as Backend VM (Managed Identity)
    participant Entra as Microsoft Entra ID
    participant KV as Azure Key Vault (RBAC + VNet ACL)
    participant DB as PostgreSQL VM (10.20.3.4)

    BE->>Entra: Request Identity Token
    Entra-->>BE: Access Token
    BE->>KV: Read DB Secret (via snet-backend Service Endpoint)
    Note over KV: Verified Key Vault Secrets User RBAC Role
    KV-->>BE: Secret Value
    BE->>DB: Connect to PostgreSQL on Private :5432
    DB-->>BE: Connection Established
```

- **Environment Isolation**: Separate Key Vaults per environment (`kv-nextops-dev-ci-01`, `kv-nextops-sbx-ci-01`, `kv-nextops-prod-ci-01`).
- **Production Safeguards**: `soft_delete_retention_days = 90` and `purge_protection_enabled = true` on `prod`.
- **RBAC Assignments**:
  - `Key Vault Administrator` → Terraform deployer / CI/CD Service Principal
  - `Key Vault Secrets User` → `backend` VM & `agent` VM Managed Identities only

---

### 2.4 Terraform Parent & Child Module Architecture

```text
Nextops-infralanding/
├── azure-pipelines.yml                         # 4-stage Azure DevOps CI/CD pipeline
├── environment/                                # Parent (Root) Modules per environment
│   ├── dev/
│   │   ├── main.tf
│   │   ├── provider.tf
│   │   ├── variable.tf
│   │   └── terraform.tfvars
│   ├── sandbox/
│   │   ├── main.tf
│   │   ├── provider.tf
│   │   ├── variable.tf
│   │   └── terraform.tfvars
│   └── prod/
│       ├── main.tf
│       ├── provider.tf
│       ├── variable.tf
│       └── terraform.tfvars
└── modules/                                    # Reusable Child Modules (data blocks + for_each)
    ├── azurerm_resource_group/
    ├── azurerm_virtual_network/
    ├── azurerm_subnet/
    ├── azurerm_network_security_group/
    ├── azurerm_linux_virtual_machine/
    ├── azurerm_bastion_host/
    ├── azurerm_key_vault/
    ├── azurerm_role_assignment/
    └── azurerm_log_analytics_workspace/
```

#### Resource Dependency Order
```mermaid
flowchart LR
    RG["Resource Group"] --> VNet["Virtual Network"]
    RG --> LAW["Log Analytics Workspace"]
    VNet --> Subnet["Subnets"]
    Subnet --> NSG["NSGs + Subnet Associations"]
    Subnet --> Bastion["Azure Bastion (Private-Only)"]
    Subnet --> KV["Azure Key Vault"]
    NSG --> VM["Private Linux VMs (SystemAssigned MI)"]
    KV --> RBAC["RBAC Role Assignments"]
    VM --> RBAC
```

---

### 2.5 Azure DevOps CI/CD Pipeline (`azure-pipelines.yml`)

```mermaid
flowchart LR
    S1["1. TerraformInitAndValidate (init + validate)"] --> S2["2. TerraformPlan (init + plan)"]
    S2 -->|"main branch only"| S3["3. ManualApproval (ManualValidation@1)"]
    S3 -->|"Approved"| S4["4. TerraformApply (init + apply)"]
```

- **Triggers**: `main` and `feature/*`
- **Environment Parameter**: Dropdown selector for `dev`, `sandbox`, or `prod` (automatically maps `environment/<env>` and `<env>_tfstatefile`)
- **Approval Gate**: `ManualApproval` and `TerraformApply` execute only on `refs/heads/main`

---

## 3. Deployment & Verification Guide

### Prerequisites Before First `terraform apply`
1. **SSH Public Key**: Replace the placeholder `admin_ssh_public_key` in `environment/<env>/terraform.tfvars` with your real public key (e.g., `~/.ssh/id_ed25519.pub` generated via `ssh-keygen -t ed25519`), or inject `TF_VAR_admin_ssh_public_key` in Azure DevOps.
2. **Globally Unique Key Vault Name**: Ensure `key_vaults.kv1.name` is globally unique across Azure (3–24 chars).
3. **Remote Backend & RBAC**: Ensure the Terraform state storage account (`testrg` / `spiderman12` / `terrastate-log`) exists and your Azure identity/Service Connection has **Owner** or **Contributor + User Access Administrator** (required for `azurerm_role_assignment`).
4. **First-Time Bootstrap Note**: For initial infrastructure provisioning (before the self-hosted agent VM exists), run the initial apply from a Microsoft-hosted agent (`ubuntu-latest`) or authenticated CLI, then switch to the private `nextops-agents` pool.

### Local CLI Execution
```powershell
cd environment/prod
terraform init
terraform validate
terraform plan
terraform apply
```

### Post-Deployment Validation (Inside Private Network / Via Bastion)
```bash
# Frontend VM (10.20.1.4)
sudo systemctl status nginx

# Backend VM (10.20.2.4)
pm2 status
curl http://localhost:3000/health

# Database VM (10.20.3.4)
sudo systemctl status postgresql

# Backend-to-Database private connectivity
nc -zv 10.20.3.4 5432
```
