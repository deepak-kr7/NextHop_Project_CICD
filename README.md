# NextHop Project — Azure Infrastructure & Application CI/CD

End-to-end **Infrastructure as Code (Terraform)** and **Application DevSecOps CI/CD (Azure Pipelines + Docker)** for deploying the **NextOps** 3-tier application on Microsoft Azure across `dev`, `qa`, and `prod` environments.

---

## Architecture Overview

```mermaid
flowchart TB
    User["Internet Users"]

    subgraph Azure["Azure Resource Group (rg-nexthop-&lt;env&gt; — canadacentral)"]
        subgraph Public["Public Entry Points"]
            FLB["Frontend Load Balancer<br/>(Port 80 — pip-lb-&lt;env&gt;)"]
            BLB["Backend Load Balancer<br/>(Ports 8000, 8002 — pip-lb-backend-&lt;env&gt;)"]
            BAS["Azure Bastion<br/>(Standard — Tunneling + IP Connect)"]
        end

        subgraph VNet["Virtual Network (vnet-nexthop-&lt;env&gt;)"]
            subgraph SNetFE["snet-frontend + NSG"]
                VMFE["vm-frontend-&lt;env&gt;<br/>(Private IP Only)<br/>Docker: nextops-dashboard (Nginx :80)"]
            end
            subgraph SNetBE["snet-backend + NSG"]
                VMBE["vm-backend-&lt;env&gt;<br/>(Private IP Only)<br/>Docker: nextops-query-service (:8000)"]
            end
            subgraph SNetPG["snet-postgres (Delegated)"]
                PG["Azure PostgreSQL Flexible Server v16<br/>(Private DNS — appdb)"]
            end
            subgraph SNetBas["AzureBastionSubnet"]
                BASNode["Bastion Host"]
            end
        end

        KV["Azure Key Vault<br/>(Auto-generated VM &amp; PG Passwords)"]
        SA["Storage Account<br/>(Standard LRS)"]
    end

    User -->|HTTP :80| FLB --> VMFE
    User -->|API :8000 / :8002| BLB --> VMBE
    VMFE -.->|API Calls via Backend LB| BLB
    VMBE -->|SSL Private DNS :5432| PG
    BAS --> BASNode -.->|SSH Tunnel| VMFE
    BASNode -.->|SSH Tunnel| VMBE
    KV -.->|Secrets| VMFE
    KV -.->|Secrets| VMBE
    KV -.->|Admin Password| PG
```

### Key Design Highlights
- **Zero Public IPs on VMs:** Frontend and Backend VMs have private IPs only. External traffic enters strictly through Azure Standard Load Balancers; admin SSH access goes through **Azure Bastion**.
- **Zero Hardcoded Passwords:** Terraform generates 20-character random passwords and stores them in **Azure Key Vault** (`vm-admin-password`, `pg-admin-password`). Both Terraform and the App Deploy pipeline read secrets dynamically from Key Vault.
- **Private Database:** Azure PostgreSQL Flexible Server v16 runs in a delegated subnet with Private DNS (`public_network_access_enabled = false`).
- **Agentless Private VM Deployment:** Application deployment uses `az vm run-command invoke` over the Azure control plane — no SSH keys, Bastion tunnels, or public IPs required during CI/CD.
- **Chained CI/CD + DevSecOps:** Once the Terraform Infra pipeline (`Nexthop_Project`) completes, the Application pipeline (`Nexthop_App_Deploy`) triggers automatically with security scanning (**Checkov**, **Gitleaks**, **Bandit**, **Trivy**) and manual approval gates.

---

## Full Repository Structure

```text
NextHop_Project_CICD/
├── README.md                                     # Project documentation (this file)
├── .gitignore                                    # Git ignore rules (tracks *.tfvars, ignores .terraform & tfstate)
│
├── Nexthop_Project/                              # ── PART 1: INFRASTRUCTURE (Terraform + Azure Pipelines) ──
│   ├── azure-pipelines.yml                       # Infra CI/CD: Init -> Validate -> Checkov -> Plan -> Approval -> Apply/Destroy
│   ├── .gitignore                                # Terraform-specific ignore rules
│   ├── environments/                             # Multi-environment root modules
│   │   ├── dev/                                  # Dev environment (VNet 10.0.0.0/16)
│   │   │   ├── main.tf                           # Calls all 11 modules & wires dependencies
│   │   │   ├── provider.tf                       # Azurerm & Random providers + Azure remote state backend
│   │   │   ├── variables.tf                      # Input variable definitions
│   │   │   ├── terraform.tfvars                  # Dev environment configuration values
│   │   │   ├── outputs.tf                        # Exports VM IPs, Key Vault ID, PG FQDN, Storage & LB Public IPs
│   │   │   └── .terraform.lock.hcl               # Provider dependency lock file
│   │   ├── qa/                                   # QA environment (VNet 10.1.0.0/16)
│   │   │   ├── main.tf / provider.tf / variables.tf / terraform.tfvars / outputs.tf / .terraform.lock.hcl
│   │   └── prod/                                 # Prod environment (VNet 10.2.0.0/16)
│   │       ├── main.tf / provider.tf / variables.tf / terraform.tfvars / outputs.tf / .terraform.lock.hcl
│   │
│   └── modules/                                  # 11 Reusable Terraform Modules
│       ├── resource_group/                       # Creates Azure Resource Groups
│       ├── virtual_network/                      # Creates Azure VNets
│       ├── subnet/                               # Creates Subnets (supports service delegation for PostgreSQL)
│       ├── nsg/                                  # Creates Network Security Groups, rules & subnet associations
│       ├── public_ip/                            # Creates Standard Static Public IPs (Bastion & Load Balancers)
│       ├── bastion/                              # Creates Azure Bastion (Standard SKU, tunneling & IP connect)
│       ├── key_vault/                            # Creates Key Vault + random passwords for VM & PostgreSQL
│       ├── linux_vm/                             # Creates Ubuntu 24.04 LTS private VMs + NICs
│       ├── postgresql/                           # Creates private PostgreSQL Flexible Server v16 + Private DNS Zone + DB
│       ├── storage_account/                      # Creates Storage Account with random 3-digit suffix
│       └── load_balancer/                        # Creates Standard Load Balancers, health probes, rules & backend pools
│
└── Nexthop_App_Deploy/                           # ── PART 2: APPLICATION CI/CD (Docker + DevSecOps) ──
    ├── README.md                                 # Short pipeline summary
    ├── app-deploy-pipeline.yml                   # App CI/CD: Clone -> Gitleaks -> Bandit -> Docker -> Trivy -> Approval -> Deploy
    └── scripts/
        ├── deploy-backend.sh                     # Executed on vm-backend-<env>: installs Docker/psql, applies SQL schema, runs query-service container
        └── deploy-frontend.sh                    # Executed on vm-frontend-<env>: installs Docker, sets .env with Backend LB IP, builds & runs dashboard container
```

---

## Part 1: Infrastructure (`Nexthop_Project`)

### Reusable Terraform Modules

| Module | Purpose |
| --- | --- |
| `resource_group` | Provisions environment-specific Resource Groups (`rg-nexthop-<env>`). |
| `virtual_network` | Creates isolated VNets per environment. |
| `subnet` | Creates `snet-frontend`, `snet-backend`, `snet-database`, `snet-postgres` (delegated to PostgreSQL Flexible Server), and `AzureBastionSubnet`. |
| `nsg` | Attaches Network Security Groups (`22`, `80` on frontend/database; `22`, `80`, `8000`, `8002` on backend). |
| `public_ip` | Allocates Standard Static Public IPs for Bastion, Frontend LB, and Backend LB. |
| `bastion` | Deploys Azure Bastion (Standard SKU with native tunneling & IP connect). |
| `key_vault` | Creates Key Vault, generates random 20-char passwords (`vm-admin-password`, `pg-admin-password`), and stores them as secrets. |
| `linux_vm` | Deploys private Ubuntu 24.04 LTS VMs (`frontend`, `backend`, optional `database`) using Key Vault credentials. |
| `postgresql` | Deploys private Azure PostgreSQL Flexible Server v16 with Private DNS Zone, `appdb` database, and `PGCRYPTO` extension. |
| `storage_account` | Creates a Standard LRS Storage Account with a random 3-digit suffix for global uniqueness. |
| `load_balancer` | Creates Frontend LB (`:80 -> vm-frontend`) and Backend LB (`:8000, :8002 -> vm-backend`) with TCP health probes. |

### Environment Configuration Summary

| Setting | `dev` | `qa` | `prod` |
| --- | --- | --- | --- |
| **Resource Group** | `rg-nexthop-dev` | `rg-nexthop-qa` | `rg-nexthop-prod` |
| **Region** | `canadacentral` | `canadacentral` | `canadacentral` |
| **VNet CIDR** | `10.0.0.0/16` | `10.1.0.0/16` | `10.2.0.0/16` |
| **State File Key** | `dev.terraform.tfstate` | `qa.terraform.tfstate` | `prod.terraform.tfstate` |
| **Frontend VM** | `vm-frontend-dev` (`Standard_F1ams_v7`) | `vm-frontend-qa` (`Standard_F1ams_v7`) | `vm-frontend-prod` (`Standard_F1ams_v7`) |
| **Backend VM** | `vm-backend-dev` (`Standard_D2s_v7`) | `vm-backend-qa` (`Standard_D2s_v7`) | `vm-backend-prod` (`Standard_D2s_v7`) |
| **Database VM** | Disabled (`enabled = false`) | Disabled (`enabled = false`) | Disabled (`enabled = false`) |
| **PostgreSQL Server** | `pg-nexthop-dev-new` (`B_Standard_B1ms`) | `pg-nexthop-qa-b18g2` (`B_Standard_B1ms`) | `pg-nexthop-prod-b18g2` (`B_Standard_B1ms`) |
| **Key Vault** | `kv-nexthop-dev-Test` | `kv-nexthop-qa-b18g2` | `kv-nexthop-prod-b18g2` |

### Remote State Backend
All environments store Terraform state in Azure Storage:
- **Resource Group:** `B18_G2_RG`
- **Storage Account:** `b18g2groupstoragedec`
- **Container:** `test`
- **Keys:** `dev.terraform.tfstate` / `qa.terraform.tfstate` / `prod.terraform.tfstate`

---

## Part 2: Application CI/CD (`Nexthop_App_Deploy`)

### Application Repositories Deployed
1. **Database Schema:** `https://github.com/devopsinsiders/nextops-database.git` (`01-extensions.sql`, `02-telemetry.sql`)
2. **Backend Query Service (FastAPI / Python):** `https://github.com/devopsinsiders/nextops-query-service.git` (runs on port `8000`)
3. **Frontend Dashboard (Vite + React + Nginx):** `https://github.com/devopsinsiders/nextops-dashboard.git` (runs on port `80`)

### Pipeline Stages (`app-deploy-pipeline.yml`)
1. **BuildAndScan:**
   - Clones all 3 application repositories.
   - Runs **Gitleaks** for secret detection.
   - Runs **Bandit** for Python SAST analysis on the backend service.
   - Builds Docker images for both Backend and Frontend to verify Dockerfiles.
   - Runs **Trivy** (`HIGH,CRITICAL`) vulnerability scans on both container images.
2. **Approval:**
   - Manual approval gate (`ManualValidation@0`) to review scan reports before deploying.
3. **DeployBackend:**
   - Dynamically discovers Key Vault name, PostgreSQL FQDN, PostgreSQL password, and Backend LB Public IP via Azure CLI.
   - Executes `scripts/deploy-backend.sh` inside private `vm-backend-<env>` using `az vm run-command invoke`.
   - Applies SQL schema to `appdb`, builds and starts the `nextops-query-service` Docker container on port `8000`, and verifies `http://<BACKEND_LB_IP>:8000/`.
4. **DeployFrontend:**
   - Fetches Backend LB Public IP and Frontend LB Public IP.
   - Executes `scripts/deploy-frontend.sh` inside private `vm-frontend-<env>` using `az vm run-command invoke`.
   - Generates `.env` with `VITE_API_BASE_URL=http://<BACKEND_LB_IP>:8000` and `VITE_COPILOT_API_BASE_URL=http://<BACKEND_LB_IP>:8002`, builds the multi-stage Node -> Nginx Docker image, starts `nextops-dashboard` on port `80`, and verifies `http://<FRONTEND_LB_IP>/`.

---

## How to Run & Deploy

### Prerequisites
- **Azure Subscription** with Contributor + User Access Administrator (or Key Vault secret permissions) for your Service Principal.
- **Remote State Storage Account** (`B18_G2_RG` / `b18g2groupstoragedec` / container `test`) — or update `provider.tf` and `azure-pipelines.yml` with your own storage account.
- **Azure DevOps Project** with an ARM Service Connection named `Nexthop` (and the [Terraform extension](https://marketplace.visualstudio.com/items?itemName=ms-devlabs.custom-terraform-tasks) installed).
- **For Local Execution:** Terraform `>= 1.6`, Azure CLI (`az`), and `az login`.

---

### Option A: Automated CI/CD via Azure DevOps (Recommended)

#### 1. Create the Infrastructure Pipeline
1. In Azure DevOps, go to **Pipelines -> New Pipeline** and connect this Git repository.
2. Select **Existing Azure Pipelines YAML file** and choose:
   ```text
   /Nexthop_Project/azure-pipelines.yml
   ```
3. Name the pipeline **`Nexthop_Project`** (required so the App pipeline can auto-trigger from it).
4. Click **Run Pipeline** and select:
   - **Target Environment:** `dev`, `qa`, or `prod`
   - **Terraform Action:** `apply` (or `destroy` to tear down)
5. Review the **Terraform Plan** and **Checkov Security Scan** results in the `Plan` stage, then approve the **Manual Approval** stage to run `terraform apply`.

#### 2. Create the Application Deployment Pipeline
1. Go to **Pipelines -> New Pipeline** -> **Existing Azure Pipelines YAML file** and choose:
   ```text
   /Nexthop_App_Deploy/app-deploy-pipeline.yml
   ```
2. This pipeline **auto-triggers** whenever `Nexthop_Project` succeeds on `main` / `master`, or you can trigger it manually by choosing the target environment (`dev`, `qa`, `prod`).
3. Review **Gitleaks**, **Bandit**, and **Trivy** scan outputs, then approve the **Manual Approval** stage to deploy DB schema, Backend container, and Frontend container.

> **Note on `workingDir` in Monorepo:** If both folders live inside this single repository (`NextHop_Project_CICD`), ensure `workingDir` in `Nexthop_Project/azure-pipelines.yml` points to `$(System.DefaultWorkingDirectory)/Nexthop_Project/environments/${{ parameters.environment }}` and `--scripts @Nexthop_App_Deploy/scripts/...` in `Nexthop_App_Deploy/app-deploy-pipeline.yml` (if running both pipelines from the monorepo root).

---

### Option B: Manual / Local Deployment

#### Step 1: Provision Infrastructure with Terraform
```bash
# 1. Login to Azure
az login

# 2. Navigate to the target environment (dev | qa | prod)
cd Nexthop_Project/environments/dev

# 3. Initialize remote backend & download providers
terraform init

# 4. Validate & review execution plan
terraform validate
terraform plan -out=tfplan

# 5. Apply infrastructure
terraform apply tfplan

# 6. View outputs (Load Balancer IPs, PostgreSQL FQDN, Key Vault ID)
terraform output
```

#### Step 2: Deploy Applications to Private VMs (via `az vm run-command`)
```bash
ENV="dev"
RG="rg-nexthop-${ENV}"

KV_NAME=$(az keyvault list -g "$RG" --query "[0].name" -o tsv)
PG_HOST=$(az postgres flexible-server list -g "$RG" --query "[0].fullyQualifiedDomainName" -o tsv)
PG_PASS=$(az keyvault secret show --vault-name "$KV_NAME" --name "pg-admin-password" --query "value" -o tsv)
PG_PASS_HEX=$(python3 -c 'import sys; print(sys.argv[1].encode().hex())' "$PG_PASS")
BACKEND_LB_IP=$(az network public-ip show -g "$RG" -n "pip-lb-backend-${ENV}" --query "ipAddress" -o tsv)
FRONTEND_LB_IP=$(az network public-ip show -g "$RG" -n "pip-lb-${ENV}" --query "ipAddress" -o tsv)

# Deploy DB Schema & Backend Container on vm-backend-<env>
az vm run-command invoke \
  --resource-group "$RG" \
  --name "vm-backend-${ENV}" \
  --command-id RunShellScript \
  --scripts @Nexthop_App_Deploy/scripts/deploy-backend.sh \
  --parameters \
    "$PG_HOST" \
    "pgadmin" \
    "$PG_PASS_HEX" \
    "appdb" \
    "https://github.com/devopsinsiders/nextops-database.git" \
    "https://github.com/devopsinsiders/nextops-query-service.git"

# Deploy Frontend Container on vm-frontend-<env>
az vm run-command invoke \
  --resource-group "$RG" \
  --name "vm-frontend-${ENV}" \
  --command-id RunShellScript \
  --scripts @Nexthop_App_Deploy/scripts/deploy-frontend.sh \
  --parameters \
    "$BACKEND_LB_IP" \
    "https://github.com/devopsinsiders/nextops-dashboard.git"

echo "Backend API:        http://${BACKEND_LB_IP}:8000/"
echo "Frontend Dashboard: http://${FRONTEND_LB_IP}/"
```

---

## Verification & Access

- **Frontend Dashboard:** `http://<FRONTEND_LB_IP>/`
- **Backend Query API:** `http://<BACKEND_LB_IP>:8000/`
- **Retrieve VM / DB Passwords from Key Vault:**
  ```bash
  az keyvault secret show --vault-name <KEY_VAULT_NAME> --name vm-admin-password --query value -o tsv
  az keyvault secret show --vault-name <KEY_VAULT_NAME> --name pg-admin-password --query value -o tsv
  ```
- **SSH into Private VMs:** Use **Azure Portal -> VM -> Connect -> Bastion** (username: `azureuser`, password from Key Vault).

---

## Cleanup / Destroy

- **Via Azure DevOps:** Run `Nexthop_Project` pipeline with `action = destroy` and select the target `environment`.
- **Locally:**
  ```bash
  cd Nexthop_Project/environments/dev
  terraform destroy
  ```
