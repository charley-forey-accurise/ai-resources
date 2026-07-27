# Terraform — Connect infrastructure (skeleton)

**This is a skeleton, not a turnkey `apply`.** It encodes the naming standard
([11](../11-naming-and-tagging.md)), tags, and the network/compute/identity shape
([09](../09-network-topology.md)) so the estate is code — one module, one set of
values per environment, no drift. Volatile pieces (Foundry model deployments,
PostgreSQL Flexible Server, private-DNS) are written as `VERIFY`/stub comments on
purpose — confirm against the current `azurerm` provider and Azure (via Azure MCP
/ Microsoft Learn) before the first real apply.

## Layout

```
terraform/
  versions.tf     providers + remote-state backend stub
  variables.tf    typed inputs (solution, env, cidrs, vm_size, tags…)
  main.tf         RGs · VNet+subnets · NSG · VM (no public IP, MI) · KV · storage
                  + AI-services & Postgres stubs (VERIFY)
  env/
    dev.tfvars    Connect dev values (add qa/uat/prd as mirrors)
```

## Use

```bash
terraform init
terraform plan  -var-file=env/dev.tfvars
terraform apply -var-file=env/dev.tfvars
```

Same code, one tfvars per environment → dev/qa/uat/prd stay mirrors. Each
**solution** (con/syn/ins) runs this with its own `subscription_id` and
`solution`/`cost_center` values — separate state, separate resources, nothing
shared ([01](../01-architecture-overview.md)).

## Before first apply — resolve these

- **arm64 SKU** (`vm_size`) — diagram says arm64; `Standard_D4pds_v5` is a
  placeholder. Confirm availability + quota in East US 2, and that all container
  images (Go, DuckDB, pyannote) have arm64 builds. See [09 decision 1](../09-network-topology.md).
- **Foundry account kind** (OpenAI vs AIServices) + model-deployment resource
  syntax for the current provider.
- **Flexible Server** delegation + pgvector enablement + private DNS zone.
- **Remote state** storage account (uncomment the backend in `versions.tf`).
- **SSH key / NAT gateway / private endpoints** — filled in as the design lands.

Manual-build the first VNet to learn it (Andrew), then let this take over the
repeatable rest.
