# 07 — Architecture Diagrams

Three views: **logical** (what talks to what), **data flow** (how documents
become answers), and **network** (how it's wired in Azure).

---

## Logical architecture

Clients hit a single VM running the whole stack in Docker. All Azure-AI calls
leave the VM over private endpoints; only Microsoft Graph and Syncify are
external SaaS, reached via controlled egress.

```mermaid
flowchart LR
    Client[Browser clients<br/>HTTPS 443]

    subgraph VM["Linux VM · Docker Compose · Caddy/nginx"]
        direction TB
        Proxy[Caddy / nginx<br/>TLS + reverse proxy]
        BE[Go backend<br/>API + agents]
        FE[React frontend<br/>static SPA]
        PG[(Postgres + pgvector<br/>docs · vectors · FTS)]
        PY[pyannote voice-ID<br/>diarization]
        AP[Activepieces<br/>workflows]
        MCP[MCP servers<br/>51 read tools]
        Proxy --> BE
        Proxy --> FE
        BE --> PG
        BE --> PY
        BE --> AP
        BE --> MCP
    end

    subgraph AZ["Azure AI · private endpoints"]
        direction TB
        FND[AI Foundry<br/>gpt-4o · 4.1 · mini · embeddings]
        SP[AI Speech<br/>STT + diarize]
        BLOB[(Blob Storage<br/>project-files)]
        KV[Key Vault<br/>secrets]
    end

    subgraph EXT["External SaaS · egress"]
        direction TB
        GRAPH[Microsoft Graph / OneDrive]
        SYNC[Syncify API]
    end

    Client --> Proxy
    BE --> FND
    BE --> SP
    BE --> BLOB
    BE --> KV
    BE --> GRAPH
    BE --> SYNC

    classDef az fill:#e8f1f7,stroke:#1c6ea4,color:#0e4b73;
    classDef ext fill:#faefdc,stroke:#a8600a,color:#a8600a;
    class FND,SP,BLOB,KV az;
    class GRAPH,SYNC ext;
```

---

## Data flow — ingestion &amp; RAG

The pipeline shared by UC-2 and UC-6. Every text source lands as embedded chunks
in pgvector; retrieval fuses vector + keyword before the model answers or
generates. Idempotent via SHA-256 content hash.

```mermaid
flowchart TB
    subgraph ING["Ingest"]
        direction LR
        S[Source<br/>upload / OneDrive] --> X[Extract<br/>PDF · DOCX · txt]
        X --> CH[Chunk<br/>1600c / 200 overlap]
        CH --> EM[Embed<br/>embedding-3-large @1024]
        EM --> DB[(pgvector<br/>HNSW + FTS · dedup by hash)]
    end

    subgraph RET["Retrieve + answer"]
        direction LR
        Q[Query<br/>user / agent] --> QE[Embed query<br/>embedding-3-large]
        QE --> HS[Hybrid search<br/>vector + FTS · RRF]
        HS --> TK[Top-k context<br/>grounded chunks]
        TK --> GEN[gpt-4o / gpt-4.1<br/>answer / generate]
        GEN --> R[Result + sources]
    end

    DB -.reads.-> HS

    classDef az fill:#e8f1f7,stroke:#1c6ea4,color:#0e4b73;
    classDef st fill:#f0f4ec,stroke:#8fb079,color:#2b3947;
    class EM,QE,GEN az;
    class DB st;
```

> Reranking (Voyage `rerank-2` today) is being dropped in favor of the RRF hybrid
> already implemented. See [08 — decisions](08-models-and-capacity.md#decisions).

---

## Network topology

First cut for discussion. One VNet in East US 2; the VM is the only compute; all
Azure-AI services are reached over private endpoints so no AI traffic touches the
public internet. External SaaS exits through a single NAT egress IP so
Syncify/Graph can be allow-listed.

```mermaid
flowchart LR
    NET[Internet<br/>users · 443]
    ADM[Admin<br/>SSH · IP allow-list]

    subgraph VNET["VNet · East US 2 · 10.20.0.0/16"]
        direction TB
        subgraph APP["snet-app · 10.20.1.0/24"]
            VM[Linux VM<br/>B4as_v2 · 16 GB<br/>Docker + Caddy<br/>system-assigned MI]
        end
        subgraph PE["snet-pe · 10.20.2.0/24"]
            P1[PE &rarr; Foundry]
            P2[PE &rarr; Speech]
            P3[PE &rarr; Blob]
            P4[PE &rarr; Key Vault]
        end
        NAT[NAT Gateway<br/>stable egress IP]
        DNS[Private DNS zones<br/>privatelink.*.azure.com]
    end

    EXT[MS Graph · Syncify<br/>external SaaS]

    NET -->|443| VM
    ADM -->|22| VM
    VM --> P1
    VM --> P2
    VM --> P3
    VM --> P4
    VM --> NAT
    NAT --> EXT

    classDef az fill:#e8f1f7,stroke:#1c6ea4,color:#0e4b73;
    classDef ext fill:#faefdc,stroke:#a8600a,color:#a8600a;
    class P1,P2,P3,P4 az;
    class NAT,EXT ext;
```

### Controls

- **Private Endpoints** for Foundry, Speech, Blob, and Key Vault, with matching
  Private DNS zones (`privatelink.openai.azure.com`, `…cognitiveservices…`,
  `…blob.core.windows.net`, `…vaultcore.azure.net`). Public network access
  disabled on those resources.
- **NSG on `snet-app`:** inbound 443 from internet (Caddy TLS), 22 from an admin
  IP allow-list only, deny-all otherwise.
- **Egress via NAT Gateway** for a stable outbound IP — so Microsoft Graph and
  Syncify can be reached (and allow-listed on their side). Azure Firewall with
  FQDN filtering is the upgrade if egress needs tightening.
- **Postgres** runs in-VM (Docker) for the pilot. For prod, moving to *Azure
  Database for PostgreSQL Flexible Server* (pgvector supported) via VNet
  integration is the clean path — noted, not requested yet.
