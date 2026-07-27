# 06 — AI Use Cases &amp; Flows

Seven AI capabilities across Connect. Each is grounded in the current codebase.
Status legend: **Live** (in production today) · **→ Foundry** (live, moving to
Azure) · **New** (net-new for this request).

---

## UC-1 — Meeting &amp; recording transcription  ·  *Live*

Audio/video → speaker-diarized transcript → structured summary (decisions, action
items, follow-ups). The transcript also feeds the knowledge base (UC-2).

```mermaid
flowchart LR
    A[Upload media<br/>Blob via SAS] --> B[Segment<br/>ffmpeg]
    B --> C[Azure Speech STT<br/>diarize &le;6 speakers]
    C --> D[Voice-ID<br/>pyannote on VM]
    D --> E[Summarize<br/>gpt-4o &rarr; JSON]
    E --> F[(Store + index<br/>Postgres)]
    classDef az fill:#e8f1f7,stroke:#1c6ea4,color:#0e4b73;
    classDef st fill:#f0f4ec,stroke:#8fb079,color:#2b3947;
    class C,E az; class F st;
```

- **Models:** Azure Speech (STT) · `gpt-4o` (summary, was Claude Opus 4.8)
- **Endpoint:** `POST …/recordings/{id}/transcribe`
- **Code:** `internal/recordings/`
- **Note:** Azure Speaker Recognition was retired → diarization runs on self-hosted pyannote on the VM.

---

## UC-2 — Semantic search &amp; project knowledge base (RAG)  ·  *→ Foundry*

Every project document — uploads, mirrored cloud files, transcripts, meeting
notes, project metadata — is chunked, embedded, and made searchable. Hybrid
vector + keyword retrieval grounds all Q&amp;A.

```mermaid
flowchart LR
    A[Extract text<br/>PDF / DOCX / txt] --> B[Chunk<br/>1600 chars, 200 overlap]
    B --> C[Embed<br/>text-embedding-3-large @1024]
    C --> D[(pgvector<br/>HNSW + FTS)]
    D --> E[Hybrid search<br/>RRF fusion]
    E --> F[Answer<br/>gpt-4o]
    classDef az fill:#e8f1f7,stroke:#1c6ea4,color:#0e4b73;
    classDef st fill:#f0f4ec,stroke:#8fb079,color:#2b3947;
    class C,F az; class D st;
```

- **Models:** `text-embedding-3-large` (was voyage-3) · `gpt-4o` (was Claude Sonnet 4.6)
- **Endpoints:** `…/projects/{id}/docs/{search,ask,backfill}`
- **Code:** `internal/knowledge/`, `internal/embed/`
- **Reranker:** Voyage `rerank-2` today — **no Foundry equivalent** (see [08 — decisions](08-models-and-capacity.md#decisions)).

---

## UC-3 — Connect AI: agentic chatbot  ·  *→ Foundry*

The primary conversational surface. Streams token-by-token, calls 13 project
tools (schedule health, critical path, earned value, forecast, doc search, live
Syncify, records), accepts images, and reasons across project / workspace / org
scope.

```mermaid
flowchart LR
    A[User message + scope<br/>&plusmn; images] --> B[gpt-4o<br/>tool-calling loop &le;10]
    B --> C[(Tools<br/>schedule / docs / records)]
    C --> B
    B --> D[Synthesize<br/>SSE stream]
    D --> E[Client<br/>deltas + sources]
    classDef az fill:#e8f1f7,stroke:#1c6ea4,color:#0e4b73;
    classDef st fill:#f0f4ec,stroke:#8fb079,color:#2b3947;
    class B,D az; class C st;
```

- **Model:** `gpt-4o` — 8k output, tool-calling, vision (was Claude Sonnet 4.6 + extended thinking)
- **Endpoint:** `POST …/chat/conversations/{id}/stream` (SSE)
- **Code:** `internal/chat/agent.go`
- **Load:** interactive, highest-volume workload — the main TPM driver.

---

## UC-4 — Schedule-intelligence narratives  ·  *→ Foundry*

Analytics (critical path, earned value, forecast, benchmark, alerts) are computed
deterministically in Go. The model only **phrases** pre-computed facts into plain
language — strictly grounded, no number invention.

```mermaid
flowchart LR
    A[(Compute metrics<br/>Go, deterministic)] --> B[Fact pack<br/>grounded JSON]
    B --> C[Narrate<br/>gpt-4o-mini]
    C --> D[Insight prose<br/>2-4 sentences]
    classDef az fill:#e8f1f7,stroke:#1c6ea4,color:#0e4b73;
    classDef st fill:#f0f4ec,stroke:#8fb079,color:#2b3947;
    class C az; class A st;
```

- **Model:** `gpt-4o-mini` — cheap, short prose (was Claude Opus 4.8)
- **Endpoint:** `…/projects/{id}/insights`
- **Code:** `internal/insights/narrate.go`
- **Guard:** every figure must match the source facts.

---

## UC-5 — AI dashboard builder (agentic)  ·  *→ Foundry*

Natural language → dashboard spec. An agentic loop edits tiles, pages, filters,
measures, and theme via a single `apply_action` tool (≤16 steps), grounded in the
connected data source's schema.

```mermaid
flowchart LR
    A[NL request + schema] --> B[gpt-4.1<br/>agentic loop &le;16]
    B --> C[(apply_action<br/>15 op types)]
    C --> B
    B --> D[Dashboard spec<br/>streamed]
    classDef az fill:#e8f1f7,stroke:#1c6ea4,color:#0e4b73;
    classDef st fill:#f0f4ec,stroke:#8fb079,color:#2b3947;
    class B az; class C st;
```

- **Model:** `gpt-4.1` — complex generation (was Claude Opus 4.8)
- **Code:** `internal/aibuilder/`
- **Also:** MCP servers expose 29 (Syncify) + 22 (Connect) read tools; they call no models themselves.

---

## UC-6 — OneDrive → project sheet, WBS &amp; baseline  ·  *New*

**The new request.** Associate a project's OneDrive folder (drawings, specs,
reference docs), vectorize it, then generate a project information sheet, a WBS,
and a baseline schedule from that context. Building blocks (mirror, ingest,
search) exist; the generation step and Graph admin consent are new.

```mermaid
flowchart LR
    A[OneDrive folder<br/>MS Graph] --> B[Mirror to Blob<br/>per project]
    B --> C[Embed<br/>text-embedding-3-large]
    C --> D[Retrieve context<br/>hybrid search]
    D --> E[Generate<br/>gpt-4.1: info sheet / WBS / baseline]
    E --> F[(Project artifacts)]
    classDef az fill:#e8f1f7,stroke:#1c6ea4,color:#0e4b73;
    classDef ext fill:#faefdc,stroke:#a8600a,color:#a8600a;
    classDef st fill:#f0f4ec,stroke:#8fb079,color:#2b3947;
    class C,E az; class A,B ext; class F st;
```

- **Models:** `gpt-4.1` (long context, multi-step) · `text-embedding-3-large`
- **New dependency:** Microsoft Graph admin consent — Entra app `da3866a0-0531-4423-8065-5c0d81d8f9f2`
- **Reuses:** `internal/connectors/cloud.go`, `internal/knowledge/`
- **Drawings:** may trigger the OCR path (UC-7) for rasterized sheets.

---

## UC-7 — Drawing OCR (title-block extraction)  ·  *Planned upgrade*

Scanned/rasterized PDF sheets with no text layer. Today: local `poppler +
tesseract` fallback. Planned: send the page image to a vision model for reliable
sheet-number / title-block extraction.

```mermaid
flowchart LR
    A[Scanned PDF<br/>no text layer] --> B[Render page<br/>poppler 200dpi]
    B --> C[gpt-4o vision<br/>replaces tesseract]
    C --> D[(Sheet metadata)]
    classDef az fill:#e8f1f7,stroke:#1c6ea4,color:#0e4b73;
    classDef st fill:#f0f4ec,stroke:#8fb079,color:#2b3947;
    class C az; class D st;
```

- **Model:** `gpt-4o` (vision) — upgrade from tesseract
- **Code:** `pkg/drawing/ocr.go`
- **Load:** low; only when text extraction fails.
