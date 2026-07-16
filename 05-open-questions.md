# Open Questions — Call Checklist

Confirm on the call:

1. **Syncify subscription ID** for the existing hosting account — and which resource group AI should live in (new `rg-syncify-ai-dev` vs existing RG).
2. **Accurise subscription** — does Insight already have an Azure subscription, or do we create / use a separate Accurise AI subscription?
3. **Same region for both?** Recommendation is `eastus` for Speech and Foundry. Any quota or compliance constraint?
4. **Dev vs Prod timing** — create Dev only this week, or Dev + Prod Speech together?
5. **Private Endpoints for Prod** — required at go-live, or public + RBAC/Key Vault acceptable until a hardening phase?
6. **Identity model** — Managed Identity where hosts support it, or Key Vault secrets for Day 1?
7. **Foundry model SKUs / quota** — which chat and embeddings deployments, and what TPM to request for Dev?
8. **Spend ownership** — who owns Syncify-company vs Accurise-company AI billing?

## Suggested call order

1. Subscriptions and RGs (1–2)
2. Agree naming from [02-azure-resources-checklist.md](02-azure-resources-checklist.md)
3. Speech Dev create path (both companies)
4. Foundry Dev + deployments (7)
5. Keys / MI (6) and network (5)
6. Spend ownership (8)
