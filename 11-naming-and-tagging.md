# 11 — Naming &amp; Tagging Standard

Andrew is the "naming police" — for good reason: in Azure you cannot rename most
resources, names have length limits, and a consistent scheme is the only thing
that lets a new engineer (or Terraform) read the estate at a glance. Decide this
once, apply it everywhere.

## Naming pattern

```
<biz>-<purpose>-<type>-<region>-<env>[-NN]
```

| Segment | Values | Notes |
| --- | --- | --- |
| `biz` | `syn` · `ins` · `con` | Syncify · Insight · Connect |
| `purpose` | `app`, `net`, `ai`, `data`, `hub`… | The workload/role |
| `type` | `rg`, `vnet`, `snet`, `vm`, `nsg`, `kv`, `st`, `pe`, `aif`, `di`, `spch`, `srch`… | Resource type |
| `region` | `e2` | East US 2 |
| `env` | `dev` · `qa` · `uat` · `prd` | Environment |
| `NN` | `01`, `02`… | Instance number — **always on VMs** (throwaway/scale), optional elsewhere |

Separator is always `-`. Keep names short — Azure enforces limits (e.g. Linux VM
computer name ≤ 63 chars; storage accounts ≤ 24 chars, lowercase, **no dashes**;
Key Vault ≤ 24 chars).

## Examples — Connect, dev

| Resource | Name |
| --- | --- |
| Resource group (app) | `con-app-rg-e2-dev` |
| Resource group (network) | `con-net-rg-e2-dev` |
| Resource group (AI) | `con-ai-rg-e2-dev` |
| VNet (spoke) | `con-vnet-e2-dev` |
| Subnets | `snet-app` · `snet-pe` · `snet-data` · `snet-integration` |
| VM | `con-app-vm-e2-dev-01` |
| NSG | `con-app-nsg-e2-dev` |
| Key Vault | `con-kv-e2-dev` |
| Storage account | `constge2dev01` *(no dashes, ≤24, lowercase)* |
| Private endpoint | `con-aif-pe-e2-dev` |
| AI Foundry (non-prod, shared) | `con-aif-e2-np` |
| AI Foundry (prod) | `con-aif-e2-prd` |
| Document Intelligence | `con-di-e2-np` |
| Speech | `con-spch-e2-np` |
| AI Search | `con-srch-e2-np` |

> The non-prod AI resources use `-np` (not an env) because one non-prod instance
> is **shared** across dev/qa/uat via *projects* — see [08](08-models-and-capacity.md)
> and [decision A-4](13-decisions-and-next-steps.md).

## Required tags

Applied to every resource (and every Foundry project):

| Tag | Value | Purpose |
| --- | --- | --- |
| `cost center` | `syncify` \| `insight` \| `connect` | Cost Management drill-down (lowercase, with the space) |
| `environment` | `dev` \| `qa` \| `uat` \| `prd` | Environment attribution |
| `owner` | e.g. `charley.forey@accurise.com` | Accountability |
| `managed-by` | `terraform` \| `manual` | Drift / IaC provenance |

Tag **at the resource level and the Foundry-project level** — that is how we
attribute shared non-prod Foundry cost back to Syncify vs Insight vs Connect.
