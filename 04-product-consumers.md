# 04 — Product Consumers

Three solutions, **three fully separate resource stacks** — nothing shared across
`syncify` / `connect` / `insight` (see the separation matrix in [01](01-architecture-overview.md)).

| Solution | Subscription | Azure AI now | Azure AI next | Prefix |
| --- | --- | --- | --- | --- |
| **Connect** | `connect` | Speech transcription | Foundry: chat, embeddings, agents, Document Intelligence | `con-` |
| **Insight** | `insight` | Speech transcription + diarization | Foundry: digests / automations | `ins-` |
| **Syncify** | `syncify` | — (no Speech day 1) | Foundry: agentic / staff workflows | `syn-` |

Each solution gets its **own** Speech, Foundry (1 prod + 1 shared non-prod),
Key Vault, storage, VNet, and VM — provisioned to the same pattern with the
solution prefix. No cross-solution keys, endpoints, or networks.

## Configuration — Key Vault references, not env secrets

Per [10](10-security-and-governance.md), **no secrets in env/system variables**.
Apps read config at runtime via managed identity; the values below are resolved
from the solution's Key Vault (or, preferably, replaced entirely by managed
identity for Azure-native services).

| Setting | Source | Notes |
| --- | --- | --- |
| `AZURE_SPEECH_*` | MI on the Speech resource (key = fallback in KV) | region `eastus2`, locale `en-US` (Insight) |
| `AZURE_FOUNDRY_ENDPOINT` | resource endpoint | non-secret |
| Foundry deployment names | config | `gpt-4o`, `gpt-4.1`, `gpt-4o-mini`, `text-embedding-3-large` — see [08](08-models-and-capacity.md) |
| `AZURE_FOUNDRY_KEY` | KV fallback only | prefer MI (Cognitive Services User) |

Confirm exact variable names with engineering as each solution's Foundry goes live.
