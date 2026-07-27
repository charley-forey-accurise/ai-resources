# 02 — Azure Resources Checklist

Definitive resource inventory for **Connect**, region **East US 2**. Naming and
tags per [11](11-naming-and-tagging.md); network per [09](09-network-topology.md);
identity per [03](03-identity-and-keys.md). Build **dev first**, then mirror to
qa/uat/prd via Terraform.

> Verify every SKU, model, and quota against current Azure at build time (Azure
> MCP / MS Learn) — do not trust stale values here.

## Per-environment resources (template: `dev`)

| # | Resource | Name (dev) | SKU / spec | Purpose |
| --- | --- | --- | --- | --- |
| 1 | Resource group (network) | `con-net-rg-e2-dev` | — | Spoke VNet, NSGs, PEs |
| 2 | Resource group (app) | `con-app-rg-e2-dev` | — | VM, disks |
| 3 | Resource group (AI) | `con-ai-rg-e2-dev` | — | Foundry links, Search, storage |
| 4 | Spoke VNet | `con-vnet-e2-dev` | `10.20.0.0/22` | Subnets: app / pe / data / integration |
| 5 | NSG | `con-app-nsg-e2-dev` | default-deny | Flow matrix in [09](09-network-topology.md) |
| 6 | VM | `con-app-vm-e2-dev-01` | `Standard_B4as_v2` (4 vCPU/16 GB), Ubuntu LTS, **no public IP** | Docker Compose host |
| 7 | OS disk | (attached) | Premium SSD ~64 GB | OS only |
| 8 | Data disk | (attached) | Premium SSD 128 GB | Docker volumes + Postgres data (survives VM reprovision) |
| 9 | Key Vault | `con-kv-e2-dev` | standard | **All** secrets ([03](03-identity-and-keys.md)) |
| 10 | Storage account | `constge2dev01` | StorageV2, LRS (dev) | Blob container `project-files`; warm/cold tiers for dehydration |
| 11 | Private endpoints | `con-*-pe-e2-dev` | — | Foundry, Speech, DI, Search, Blob, KV |

## Shared AI resources (not per-env)

| # | Resource | Name | Notes |
| --- | --- | --- | --- |
| 12 | AI Foundry — non-prod | `con-aif-e2-np` | Shared; **projects** dev/qa/uat |
| 13 | AI Foundry — prod | `con-aif-e2-prd` | Prod only |
| 14 | Speech | `con-spch-e2-np` / `-prd` | STT + diarization |
| 15 | Document Intelligence | `con-di-e2-np` / `-prd` | OCR / layout for PDFs, Office, scans |
| 16 | AI Search (proposed) | `con-srch-e2-np` / `-prd` | Semantic ranker (reranking) — see [08](08-models-and-capacity.md) |

## Foundry model deployments

Create in the non-prod Foundry (dev/qa/uat projects) and prod Foundry. TPM asks
and rationale in [08](08-models-and-capacity.md): `gpt-4o`, `gpt-4.1`,
`gpt-4o-mini`, `text-embedding-3-large` (@1024), optional `o4-mini`.

## Hub (shared connectivity)

| Resource | Name | Purpose |
| --- | --- | --- |
| Hub VNet | `con-hub-vnet-e2` | `10.10.0.0/22`; peered to all spokes |
| Firewall / NAT | `con-hub-fw-e2` | Egress + FQDN filtering (Graph, Syncify) |
| Bastion | `con-hub-bas-e2` | Admin SSH (no public SSH) |
| Private DNS zones | `privatelink.*` | Linked to every spoke |

## Day-1 create order (dev)

1. Confirm the `connect` subscription + delete stray sandbox sub.
2. Hub VNet + firewall + private DNS zones (manual first VNet — learning).
3. Connect dev spoke VNet + subnets + NSG; peer to hub.
4. VM (no public IP) with split OS/data disks; assign system-assigned identity.
5. Key Vault; grant VM identity *Secrets User*; load secrets ([03](03-identity-and-keys.md)).
6. Foundry (non-prod) + model deployments; Speech; Document Intelligence; Blob; (AI Search).
7. Private endpoints + DNS for each PaaS; disable public network access on them.
8. Smoke-test transcription + embeddings + chat via managed identity.
9. Terraform-ize; mirror to qa → uat → prd.

## Portal / docs shortcuts

- [Azure AI Foundry](https://ai.azure.com/) · [Speech REST](https://learn.microsoft.com/en-us/azure/ai-services/speech-service/rest-speech-to-text) · [Document Intelligence](https://learn.microsoft.com/en-us/azure/ai-services/document-intelligence/)

Do not put real keys in this repo.
