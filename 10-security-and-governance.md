# 10 — Security &amp; Governance (SOC 2)

Built SOC 2 compliant **out of the gate**, not retrofitted. Operating assumption:
*the attacker is already inside the network and on the VM.* Every control below
follows from that.

## Identity &amp; access

- **PIM / just-in-time (human admin).** Entra P2 + Privileged Identity Management.
  No standing owner/contributor. Each day, activate the minimum role
  (contributor; owner only when changing permissions) for ~10h with a
  justification; activations are audited. Standing access is being pulled at end
  of week.
- **Managed identities everywhere (workloads).** No API keys where avoidable.
  The VM's system-assigned identity gets:
  - *Cognitive Services User* on Foundry, Speech, Document Intelligence
  - *Search Index Data Contributor* on AI Search (if adopted)
  - *Storage Blob Data Contributor* on the storage account
  - *Key Vault Secrets User* on the vault
- **Connect → Syncify** authenticates with a **managed identity / Entra workload
  identity** (federation), not a shared key — least privilege, no rotation debt.
  API layer only; never direct SQL.

<a name="secrets"></a>
## Secrets — Key Vault, no exceptions

- **All** secrets live in Key Vault (`con-kv-e2-*`). **Zero** secrets in env vars
  or system variables — that is a SOC 2 non-starter. The app reads secrets at
  runtime via its managed identity.
- Where a key is genuinely unavoidable (a third-party with no Entra support), the
  key lives in Key Vault and is referenced, never inlined.
- **Action now:** refactor the current `.env`-based config to Key Vault
  references, and **rotate + delete** the leaked test keys in
  `.env.bak.consolidate-test` (live-looking Anthropic / Speech / Voyage values).

## Two-layer authorization (defense in depth)

A single misconfiguration must not expose data. Two independent gates:

1. **Application RBAC** — org → user → resource, *and* document classification
   (e.g. a user may see *scheduling* docs but not *pricing* docs; "garage" vs
   "data center" vs supervisor-of-both). Consider reusing Syncify's existing
   auth/authz (Jay's work) as plug-and-play — see [open question C-3](13-decisions-and-next-steps.md).
2. **Network / identity gate** — private networking; internal-only surfaces (the
   intelligent operating system) reachable only via VPN; externally-exposed
   surfaces (dashboards, custom apps) behind WAF and, where it fits, per-tenant
   URLs (`netflix.connect.accurise.com`) + conditional access.

If layer 1 is misconfigured, layer 2 still contains the blast radius.

<a name="external-processors--baa"></a>
## External processors &amp; BAA

Keep data close to Azure — it's easier to sell and keeps governance simple. The
moment data leaves Azure to a third party (e.g. Voyage/MongoDB for embeddings),
that party **must** sign a **BAA (Business Associate Agreement)** so they are
liable for a breach on their side. Decision framework for any external service:

| Path | Data leaves Azure? | BAA needed? | Maintenance | Note |
| --- | --- | --- | --- | --- |
| Azure-native (AI Search semantic ranker, Foundry embeddings) | No | No | Low | **Preferred** |
| Self-host OSS in an Azure microservice | No | No | **High** (you babysit it — licensing/CVEs/abandonment risk) | Keeps data in Azure |
| External SaaS (Voyage) | **Yes** | **Yes** | Low | Best capability today, but governance + BAA overhead |

Open-source caveat (Andrew): free is a blessing and a curse — license changes,
projects going cold, and CVE liability all land on us. A paid vendor is
contractually on the hook for their libraries; OSS you maintain yourself.

## Data governance

- **Synthetic / desensitized data in lower environments.** No real client PII
  (SSNs, cards, phones) in dev/qa/uat — mask/replace it. Models may still train
  in lower envs; the restriction is on *customer* data, not model artifacts.
- **Data lifecycle — dehydrate / rehydrate.** Databases cannot grow forever. When
  a project/dashboard is done: export to CSV + zip its documents → Blob **warm**
  → **cold** (cheap) storage. On a litigation event, **rehydrate** into prod
  (account for schema evolution when re-importing). Construction is highly
  litigious — this is not optional.
- **Encryption** at rest (platform) and in transit (TLS everywhere; PE-only).

## Observability

- **Application logging** with levels `error / warn / info / debug`, and a
  **runtime-adjustable level** the app polls (flip from the frontend, no
  restart — like JIRA). Higher environments run at `error`+`warn` only; `info`
  lines stay concise (`received → processed → returned`), `debug` dumps detail.
- **Audit log is a separate animal from the app log** — its own store,
  append-only, retained for legal/compliance. Do not commingle with application
  logs.
- Centralize in Azure Monitor / Log Analytics; alert on failures so we learn
  about an incident from monitoring, not from a customer.

## Threat posture

- Dashboards + custom apps will be **internet-exposed** → WAF, per-tenant
  isolation, AI-driven probing is a real threat. The intelligent operating system
  stays **internal-only** (VPN).
- Assume breach: the app's identity must be least-privilege so a compromised
  process cannot reach Syncify or sibling services freely.
- Planned: an **ethical-hacking engagement** once the platform is mature, run
  without prior notice, to test detection and alerting.
