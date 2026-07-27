# Azure AI Resources — Accurise / Syncify

**Audience:** Andrew (Azure provisioning)  
**Owner:** Charley Forey  
**Products:** Syncify, Connect, Insight

## Start here

1. Skim **Why this matters** and **What the keys unlock** below.
2. Read [01-architecture-overview.md](01-architecture-overview.md) for subscription layout and diagram.
3. On the call: [02-azure-resources-checklist.md](02-azure-resources-checklist.md) and [05-open-questions.md](05-open-questions.md).
4. For Connect specifically — the AI use cases, flow diagrams, model map and capacity asks: [06](06-ai-use-cases.md)–[08](08-models-and-capacity.md).

**Dual-company split:** Syncify Azure → Syncify + Connect. Accurise Azure → Insight. No shared keys across companies.

---

## Why this matters

Construction and consulting delivery run on schedules, meetings, and project documents. Today that knowledge is scattered across recordings, Syncify schedules, RFIs/specs, and staff notes. Azure AI Speech and Azure AI Foundry let our platforms **turn that material into searchable, actionable intelligence** — inside the products teams already use — instead of one-off tools outside the workflow.

| Outcome | Value |
|---------|--------|
| Meetings become structured project knowledge | Less lost context; faster handoffs between field, PMs, and consultants |
| Project data becomes retrievable (vector search) | Ask the system, not dig through folders and Gantt rows |
| Agents that can read schedules and take gated actions | Chat / copilots grounded in live project truth via MCP tools |
| Agentic automations (WBS, schedule drafts, digests) | Hours of manual schedule setup and narrative work compressed |

Speech handles **audio → text**. Foundry handles **reasoning, embeddings, chat, and tool-using agents**. Both are required for the stack below.

---

## What we are building

### 1. Meeting & project audio transcription (Speech)

**Products:** Connect (client / project recordings), Insight (internal Accurise recordings)

**What Speech keys do:** Authenticate backend calls to Azure AI Speech for speech-to-text (and diarization where enabled). Audio lands in our storage; **app backends** call Speech — keys stay server-side.

**Value:** Searchable transcripts, speaker-aware notes, and a clean text feed into summarization and knowledge pipelines. Without Speech, recordings stay opaque files.

### 2. Vectorize project data & knowledge retrieval (Foundry embeddings)

**Products:** Connect first (schedules, specs, transcripts, project docs mirrored for client dashboards); Insight for internal ops knowledge later as Foundry lands

**What Foundry keys do:** Call embedding models to vectorize chunks of project content, and chat/reasoning models to answer over that context.

**Value:** Semantic search across schedules and documents (“what slipped last month?”, “where is the waterproofing spec?”) instead of keyword-only lookup. Foundation for copilots that cite real project material.

### 3. Agentic insights & schedule intelligence (Foundry)

**Products:** Connect (schedule health, change forensics, risk narration over Syncify-mirrored data); Syncify later for native schedule intelligence

**What Foundry keys do:** Power LLM analysis over structured schedule/change data — narratives, risk flags, executive-ready summaries.

**Value:** PMs and clients get **explained** schedule state, not just charts. Surfaces delays, logic issues, and change impact faster.

### 4. AI chatbot with MCP tools for actions (Foundry + product MCP)

**Products:** Connect chatbot grounded in schedule/project tools; Syncify and Insight staff MCP already expose operational APIs — Foundry agents will call those tools under existing auth/permission gates

**What Foundry keys do:** Run the agent loop (plan → tool call → answer). MCP servers remain the **action boundary** (HTTP + roles); Foundry does not bypass product APIs or touch databases directly.

**Value:** Natural-language questions that resolve against live project data, with **controlled actions** (create/update only where permissions and confirmation rules allow) — not a free-form bot with god-mode access.

### 5. Agentic automations — WBS / schedule creation & ops digests (Foundry)

**Products:** Syncify (WBS/schedule drafting and enrichment under schedule-of-record rules); Insight (weekly digests, action extraction from meetings); Connect (client-facing narratives from the same automations where appropriate)

**What Foundry keys do:** Generate structured proposals (WBS outlines, task breakdowns, summaries, action lists) that humans review before commit to the system of record.

**Value:** Faster project setup and recurring status work; Syncify stays schedule authority — AI proposes, product rules and users confirm.

---

## What each Azure service unlocks

| Service | Env / keys | Used for | Not used for |
|---------|------------|----------|--------------|
| **Azure AI Speech** | `AZURE_SPEECH_KEY`, `AZURE_SPEECH_REGION` (+ `AZURE_SPEECH_LOCALE` on Insight) | Transcription (and diarization) of meeting / project audio | LLM chat, embeddings, or agent tool loops |
| **Azure AI Foundry** | `AZURE_FOUNDRY_KEY`, endpoint, model deployment names | Chat/reasoning models, embeddings for vectorization, agentic workflows and automations | Raw speech-to-text (that stays on Speech) |

**Provisioning priority**

1. **Now** — Speech Dev (Connect + Insight code already expects keys)
2. **Next** — Foundry Dev + chat + embeddings deployments (unlocks vectorization, chat, agents, automations)
3. **Later** — Prod, Private Endpoints; Syncify as primary Foundry consumer for schedule/WBS automations

Detail on subscription layout: [01-architecture-overview.md](01-architecture-overview.md). Secret map: [03-identity-and-keys.md](03-identity-and-keys.md). Per-product env table: [04-product-consumers.md](04-product-consumers.md).

---

## Docs

| Doc | Purpose |
|-----|---------|
| [01-architecture-overview.md](01-architecture-overview.md) | What / where / how — subscription + diagram |
| [02-azure-resources-checklist.md](02-azure-resources-checklist.md) | Exact resources to create |
| [03-identity-and-keys.md](03-identity-and-keys.md) | Secret map and identity |
| [04-product-consumers.md](04-product-consumers.md) | Apps → env vars |
| [05-open-questions.md](05-open-questions.md) | Call checklist |
| [06-ai-use-cases.md](06-ai-use-cases.md) | Connect — the 7 AI use cases, each with a flow diagram, models, and status |
| [07-architecture-diagrams.md](07-architecture-diagrams.md) | Connect — logical architecture · ingestion & RAG data flow · network topology (Mermaid) |
| [08-models-and-capacity.md](08-models-and-capacity.md) | Connect — model migration map · token throughput (TPM) · region · identity · Graph · decisions |
