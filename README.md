# Azure AI Resources — Accurise / Syncify

**Audience:** Andrew (Azure provisioning)  
**Owner:** Charley Forey  
**Products in scope:** Syncify, Connect, Insight

## Start here

1. Read [01-architecture-overview.md](01-architecture-overview.md) first (a few minutes).
2. On the call, use [02-azure-resources-checklist.md](02-azure-resources-checklist.md) and [05-open-questions.md](05-open-questions.md).
3. Dual-company split: Syncify Azure hosts Syncify + Connect; Accurise Azure hosts Insight. No shared keys across companies.

## Docs

| Doc | Purpose |
|-----|---------|
| [01-architecture-overview.md](01-architecture-overview.md) | What / where / how — primary read |
| [02-azure-resources-checklist.md](02-azure-resources-checklist.md) | Exact resources to create |
| [03-identity-and-keys.md](03-identity-and-keys.md) | Secret map and identity |
| [04-product-consumers.md](04-product-consumers.md) | Apps → env vars → use cases |
| [05-open-questions.md](05-open-questions.md) | Call checklist |

## Priority

1. **Now** — Speech Dev (Connect + Insight already expect keys)
2. **Next** — Foundry Dev + model deployments
3. **Later** — Prod, Private Endpoints; Syncify as Foundry consumer
