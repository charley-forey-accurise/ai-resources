# 01 — Architecture Overview

Subscriptions, environments, and cost — the top-level shape everything else fits
into. Supersedes the pre-meeting version (which folded Connect into Syncify).

## Subscriptions — one per line of business

| Subscription | Products | Notes |
| --- | --- | --- |
| `syncify` | Syncify | Live production — **do not destabilize**. Connect reaches it via the API layer only. |
| `insight` | Insight | Accurise internal. |
| **`connect`** | **Connect** | **New, peeled out.** What this team builds. Scope of this repo. |

The accidental sandbox "subscription one" is being deleted (Andrew). No shared
keys or endpoints across subscription boundaries.

### Separate resources per solution (nothing shared)

Each solution gets its **own** full stack — own network, compute, secrets, and AI.
Same pattern, different prefix; resources are never shared across solutions.

| Resource | Syncify | Connect | Insight |
| --- | --- | --- | --- |
| VNet / subnets | `syn-vnet-e2-*` | `con-vnet-e2-*` | `ins-vnet-e2-*` |
| VM | `syn-app-vm-e2-*` | `con-app-vm-e2-*` | `ins-app-vm-e2-*` |
| Key Vault | `syn-kv-e2-*` | `con-kv-e2-*` | `ins-kv-e2-*` |
| Foundry (prd + shared np) | `syn-aif-e2-*` | `con-aif-e2-*` | `ins-aif-e2-*` |
| Speech | `syn-spch-e2-*` | `con-spch-e2-*` | `ins-spch-e2-*` |
| Storage | `synstg*` | `constg*` | `insstg*` |

Full naming rules in [11](11-naming-and-tagging.md); per-resource inventory in [02](02-azure-resources-checklist.md).

## Environments — four per business

`dev` → `qa` → `uat` → `prd`, with **one resource group per environment** and hard
separation. Lower environments are cheaper and where the team iterates; UAT is a
close mirror of prod (the release dress rehearsal); prod is scaled up and has no
liberties. Keeping them mirrors avoids "works in QA, breaks in UAT" drift —
which is exactly why we drive them from Terraform ([12](12-cicd-and-iac.md)).

```mermaid
flowchart TB
    subgraph CON["connect subscription"]
        direction LR
        D["dev RG"]
        Q["qa RG"]
        U["uat RG"]
        P["prd RG"]
    end
    HUB["Hub RG — egress · DNS · Bastion"]
    HUB --- D
    HUB --- Q
    HUB --- U
    HUB --- P
```

**AI Foundry does not follow one-per-environment.** Per [decision A-4](13-decisions-and-next-steps.md):
one **prod** Foundry + one **shared non-prod** Foundry, with dev/qa/uat as
separate *projects* inside the non-prod instance. Cheaper and simpler to manage;
cost is still attributed per project via tags.

## Cost model

- **Subscription-level** drill-down in Azure Cost Management (one per business).
- **`cost center` tag** (lowercase, with the space) on every resource *and* every
  Foundry project: `syncify` | `insight` | `connect`. This is what attributes the
  shared non-prod Foundry back to each business. Full tag set in
  [11](11-naming-and-tagging.md).

## Region

**East US 2** for everything — East US is currently capacity-constrained
(confirmed with Microsoft). Co-locating VM, AI, storage, and data in one region
keeps private-endpoint networking simple and avoids cross-region egress.

See [09 — Network topology](09-network-topology.md) for how the subscriptions and
environments map onto VNets, subnets, and the hub, and
[13 — Decisions &amp; next steps](13-decisions-and-next-steps.md) for what's decided
vs still open.
