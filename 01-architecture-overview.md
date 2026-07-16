# Architecture Overview — Azure AI Speech & Foundry

**For:** Andrew Bilukha  
**From:** Charley Forey  
**Scope:** Syncify, Connect, Insight

## Objective

We are adding Azure AI Speech (speech-to-text) and Azure AI Foundry (foundation models for agentic workflows, reasoning, and tool integrations) across our products. Connect and Insight already call Speech via env vars; Foundry is the Azure path for LLM, embeddings, and agent work.

## Where it lives (subscription recommendation)

Two businesses → two Azure billing boundaries.

| Company | Products | Azure home | Provision |
|---------|----------|------------|-----------|
| **Syncify** | Syncify, Connect | Existing Syncify hosting account | Speech + Foundry (shared in that account) |
| **Accurise** | Insight | Separate Accurise account / subscription | Speech + Foundry (separate) |

- Same company: one Speech + one Foundry resource **per environment** (Dev, Prod).
- Different company: **no shared keys or endpoints**.
- Preferred region: **eastus** (already assumed in Connect and Insight).
- Confirm exact subscription IDs and resource group placement on the call — see [05-open-questions.md](05-open-questions.md).

```mermaid
flowchart TB
  subgraph syncifyCo [Syncify_Azure]
    SF_Speech[Speech]
    SF_Foundry[Foundry]
    ConnectApp[Connect]
    SyncifyApp[Syncify]
    ConnectApp --> SF_Speech
    ConnectApp --> SF_Foundry
    SyncifyApp --> SF_Foundry
  end
  subgraph accuriseCo [Accurise_Azure]
    AC_Speech[Speech]
    AC_Foundry[Foundry]
    InsightApp[Insight]
    InsightApp --> AC_Speech
    InsightApp --> AC_Foundry
  end
```

## What we are building

| Product | Company | Now | Next |
|---------|---------|-----|------|
| **Connect** | Syncify | Speech transcription of project / meeting audio | Foundry for summaries, agents, tool workflows |
| **Insight** | Accurise | Speech transcription + diarization for internal recordings | Foundry for digests, reasoning, automations |
| **Syncify** | Syncify | — (no Speech Day 1) | Foundry for agentic schedule / staff workflows |

Billing is on Azure resources, not per-app API licenses. Connect client orgs share the Connect backend — they do not each get Cognitive keys.

## Network

- **Dev:** Public endpoints + Key Vault (or Managed Identity) are acceptable.
- **Prod:** Prefer Private Endpoints where supported — size and path on the call.
- Apps reach Speech/Foundry from existing app backends (VMs / App hosts already on Azure). No cross-company traffic for AI keys.

## Priority

1. **Now** — Speech Dev for Connect (Syncify Azure) and Insight (Accurise Azure)
2. **Next** — Foundry Dev + chat/embeddings model deployments in each company
3. **Later** — Prod resources, Private Endpoints, Syncify Foundry consumers

## Success

- Resources exist in the correct company subscription with clear naming and tags
- Dev Speech keys (or MI) delivered securely — Connect and Insight can smoke-test transcription
- Foundry endpoints + deployment names documented per company
- Prod / Private Endpoint decision recorded

## What we need from you

See [05-open-questions.md](05-open-questions.md). Detail for create-steps: [02-azure-resources-checklist.md](02-azure-resources-checklist.md). Keys: [03-identity-and-keys.md](03-identity-and-keys.md). App env map: [04-product-consumers.md](04-product-consumers.md).
