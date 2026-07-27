# 08 — Models, Capacity, Region &amp; Decisions

Everything Andrew needs to size Foundry and Speech.

---

## Model &amp; embedding migration map

Every model call in the codebase, mapped from the test-scaffold provider to its
Foundry target. This is the concrete list of model **deployments** to create in
Connect's Foundry (`con-aif-e2-np` non-prod / `con-aif-e2-prd` prod). Syncify and
Insight each provision their **own** Foundry to the same pattern — AI resources
are never shared across solutions.

| Function | Today (test) | Foundry target | Why this model |
| --- | --- | --- | --- |
| Chatbot (UC-3) | Claude Sonnet 4.6 | `gpt-4o` | Fast, streaming, tool-calling, vision |
| Knowledge RAG (UC-2) | Claude Sonnet 4.6 | `gpt-4o` | Same tier; shares the chat deployment |
| Meeting summary (UC-1) | Claude Opus 4.8 | `gpt-4o` | Structured JSON, moderate context |
| OCR vision (UC-7) | tesseract | `gpt-4o` | Vision-capable |
| Dashboard builder (UC-5) | Claude Opus 4.8 | `gpt-4.1` | Complex agentic generation |
| Doc generation (UC-6) | — | `gpt-4.1` | Long context, multi-step reasoning |
| Insight narration (UC-4) | Claude Opus 4.8 | `gpt-4o-mini` | Short grounded prose — cost-optimal |
| Embeddings (UC-2, 6) | Voyage voyage-3 (1024d) | `text-embedding-3-large` | `dimensions=1024` → **no schema change** |
| Reranking (UC-2) | Voyage rerank-2 | *none* | No Foundry reranker → see decision |
| Transcription (UC-1) | Azure AI Speech — already deployed | Azure AI Speech | Formalize + Key Vault + MI |
| Diarization (UC-1) | pyannote (self-hosted on VM) | pyannote (VM) | No Azure equivalent since retirement |

---

## Capacity &amp; token throughput

Requested quota per deployment, in tokens-per-minute (TPM). Dev tier sizes the
pilot; prod is a planning estimate to flag lead-time now for the higher-demand
models.

| Deployment | SKU | Serves | Dev TPM | Prod TPM (est.) | Approval |
| --- | --- | --- | ---: | ---: | --- |
| `gpt-4o` | Global Standard | Chat, RAG, summary, vision | 300 K | 2 M | Usually fast |
| `gpt-4.1` | Standard | Dashboard + doc/WBS generation | 150 K | 500 K | **Longer lead** |
| `gpt-4o-mini` | Standard | Narration, cheap tasks | 100 K | 400 K | Fast |
| `text-embedding-3-large` | Standard | All embeddings (bulk backfill) | 350 K | 1 M | Generous default |
| `o4-mini` *(optional)* | Standard | Heavy schedule reasoning | 100 K | 300 K | **Slower — request early** |

### Sizing assumptions

- **Chat** is the driver: a tool-heavy turn re-sends growing context across up to
  10 steps, so we budget ~30 K tokens per user message. Dev peak ≈ 10 msg/min →
  300 K TPM; prod scales with concurrent orgs.
- **Embeddings** are cheap per-token but *bursty* — a full org backfill can be
  millions of tokens over a few minutes, so it wants the highest TPM headroom.
- **Generation (`gpt-4.1`)** is low-frequency but high per-job (retrieve 20–40
  chunks + multi-step output ≈ 60–100 K tokens/job). Needs burst headroom and
  long context more than sustained TPM.
- **Speech** is separate from TPM: request the **Standard S0** tier (batch/fast
  transcription, `api-version 2024-11-15`), region East US 2.

> **Lead time:** the two to get moving now are `gpt-4.1` and (if we go for it)
> `o4-mini`. `gpt-4o`, `gpt-4o-mini`, and `text-embedding-3-large` are typically
> quick.

---

## Region — East US 2

Existing Speech + apps are on East US; recommendation is to **consolidate
everything on East US 2**.

- **Foundry / Azure OpenAI:** East US 2 is a primary OpenAI region with the
  broadest, earliest model availability and generally higher/faster-approved
  quota. This is the deciding factor.
- **Speech:** trivially re-pointed — one env change (`AZURE_SPEECH_REGION=eastus2`)
  plus a new resource. Co-locating avoids cross-region latency and egress.
- **Blob + VM + (future) Postgres:** same region keeps private-endpoint
  networking simple and egress-free.

Net: one region, one VNet, no cross-region hops. The only reason to split would
be a specific model that's East-US-only — worth a quick check against the current
East US 2 catalog before locking it.

---

## Identity &amp; secrets

Recommendation for the Managed-Identity-vs-Key-Vault question: **use both, by
type of secret.**

- **Managed Identity for Azure-native services.** VM system-assigned identity with
  *Cognitive Services User* on Foundry + Speech and *Storage Blob Data
  Contributor* on the storage account. Entra ID tokens, no long-lived keys in the
  container env. `AZURE_FOUNDRY_KEY` / `AZURE_SPEECH_KEY` become a fallback, not
  the primary.
- **Key Vault for unavoidable external secrets.** `con-kv-e2-*` holds the
  Microsoft Graph client secret, SendGrid key, Syncify credentials, JWT signing
  secret, and the Foundry/Speech keys as fallback. VM identity gets *Key Vault
  Secrets User*.

> **Housekeeping:** a working-tree file `.env.bak.consolidate-test` currently
> contains live-looking Anthropic/Speech/Voyage keys — rotate and delete as part
> of standing this up.

---

## Microsoft Graph / OneDrive (UC-6)

- **Entra app:** `da3866a0-0531-4423-8065-5c0d81d8f9f2` (Accurise tenant)
- **Blocking on:** admin consent for the Graph permission
- Today the OneDrive connector uses **delegated** `/me/drive` access
  (`Files.Read.All`, acts as the connecting user).

**Decision — Graph scope.** Delegated (`Files.Read.All`) is least-privilege and
fine for a pilot where a user initiates the association. If vectorization must run
*unattended* as a background job with no user present, that needs **application**
permission (`Files.Read.All` app-only, or the narrower `Sites.Selected`) — broader,
and requires admin consent either way. Recommendation: start delegated for the
pilot; escalate to app-only `Sites.Selected` if/when background generation is
needed.

---

<a name="decisions"></a>
## Decisions for the call

Mapped to the eight open questions in `05`, plus three that surfaced from the code.

| # | Question | Proposed answer |
| --- | --- | --- |
| 1 | Subscription + RG placement | Connect's **own** subscription; `con-*-rg-e2-dev` |
| 2 | Separate resources per solution | Syncify · Connect · Insight each own subscription + full stack; **nothing shared** |
| 3 | Region for Speech + Foundry | **East US 2**, consolidate Speech there |
| 4 | Dev-only now, or Prod too? | Dev this week; prod names reserved with `-prod` |
| 5 | Private Endpoints mandatory at launch? | PEs for Foundry + Key Vault now; Blob/Speech can defer |
| 6 | Managed Identity vs Key Vault | Both — MI for Azure services, KV for external secrets |
| 7 | Foundry deployment types + TPM | 4–5 deployments per tables above; flag `gpt-4.1` lead time |
| 8 | Cost allocation | `cost center` tag per resource/project: `syncify` \| `connect` \| `insight` |
| 9 | Reranker with no Foundry equivalent | Drop it, keep RRF hybrid; AI Search semantic ranker later if needed |
| 10 | Graph: delegated vs app-only | Delegated for pilot; app-only later |
| 11 | VM sizing + arch | Diagram specifies **arm64** — pick an ARM SKU (not `B4as_v2`/AMD); Postgres is **managed** in `snet-data`. See [09](09-network-topology.md) |

### The ask, in one line

Create the **connect** subscription resources in East US 2 — `con-*-rg-e2-dev`,
Speech (S0), Foundry (`con-aif-e2-np`) with the five model deployments above,
Document Intelligence, Key Vault (`con-kv-e2-dev`), storage — plus admin consent on
Entra app `da3866a0-0531-4423-8065-5c0d81d8f9f2` for Microsoft Graph
`Files.Read.All`. Wire the VM's managed identity to all. Syncify and Insight
mirror this pattern in their own subscriptions.
