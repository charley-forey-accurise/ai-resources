# 05 — Open Questions (superseded)

> **Superseded by [13 — Decisions &amp; Next Steps](13-decisions-and-next-steps.md).**
> This pre-meeting checklist (two-company, `eastus`, PE-optional) was resolved and
> replaced in the 2026-07-27 session. See `13` for the current decisions, the
> remaining open questions, and the plan of attack.

Quick pointers to where the old questions now live:

| Old question | Now answered in |
| --- | --- |
| Subscription IDs + RG placement | [01](01-architecture-overview.md) — three subscriptions (`syncify`/`connect`/`insight`), RG per env |
| Region | [01](01-architecture-overview.md) / [08](08-models-and-capacity.md) — **East US 2** |
| Dev vs Prod timing | [13 §D](13-decisions-and-next-steps.md) — dev first, then qa/uat/prd |
| Private Endpoints | [09](09-network-topology.md) — PE-only, no public IPs |
| Identity model | [03](03-identity-and-keys.md) / [10](10-security-and-governance.md) — managed identity + Key Vault, PIM/JIT |
| Foundry SKUs / TPM | [08](08-models-and-capacity.md) |
| Spend ownership | [11](11-naming-and-tagging.md) — `cost center` tag per solution |
