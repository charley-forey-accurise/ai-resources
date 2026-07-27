# 14 — Authorization &amp; Multi-Tenancy

The biggest **unresolved** architecture from the meeting. Andrew's framing:
two-layer security, and the "Netflix garage vs data center vs supervisor" +
"scheduling docs but not pricing docs" examples. This doc proposes the model and
names what still needs Colin/Berkay. Related: [10 §two-layer authorization](10-security-and-governance.md),
[open questions C-2/C-3](13-decisions-and-next-steps.md).

## Two layers (defense in depth)

A single misconfiguration must not expose data. Every request passes **both**:

1. **Network / identity gate** — private networking; internal-only surfaces via
   VPN; external surfaces behind WAF + per-tenant URL
   (`netflix.connect.accurise.com`) + conditional access.
2. **Application authorization** — tenant → user → role → resource scope → **data
   classification**, enforced in the API layer on every call.

If layer 2 is misconfigured, layer 1 still contains the blast radius (and vice
versa).

## Tenant isolation — the fork

The decision that most affects cost, blast radius, and SOC 2 posture. All three
work on Postgres (what we already run).

| Model | Isolation | Cost / ops | When |
| --- | --- | --- | --- |
| **Shared DB + Row-Level Security** | Logical (RLS policy on `tenant_id`) | Lowest — one DB, one migration | **Recommended for MVP / SMB tenants** |
| **Schema-per-tenant** | Strong logical (separate schema) | Medium — N schemas, fan-out migrations | Enterprise tenants wanting separation |
| **DB-per-tenant** | Physical | Highest — N servers/DBs, N backups | Contractual / regulated isolation only |

**Recommendation:** start **shared DB + RLS** for Connect, with `tenant_id` on
every row and a Postgres RLS policy that is *on by default* (deny if no tenant in
session context). Keep a clean path to promote a specific enterprise tenant to
its own schema/DB later without an app rewrite. Do **not** start with
DB-per-tenant — it's premature cost and ops load ([ponytail]).

> RLS is the second security layer for data: even if application code forgets a
> `WHERE tenant_id`, the database still refuses cross-tenant rows. That's exactly
> the "misconfig-proof" property Andrew asked for.

## RBAC data model

```
Tenant (org)  1───*  User
Tenant        1───*  Role            (e.g. viewer, editor, supervisor, admin)
User          *───*  Role            (per tenant)
Role          *───*  ResourceScope   (project / folder / dashboard)
Role          *───*  ClassificationGrant  (which data classes the role may see)
Resource/Doc  1───1  Classification  (assigned at ingest)
```

- **Resource scope** answers *which* projects/folders (garage vs data center).
- **Classification grant** answers *which kinds* of content within scope
  (scheduling vs pricing). A supervisor role holds both scopes; a garage role
  holds only the garage scope.

## Data classification (drives access, retention, and env placement)

Assigned to every document at ingest; see also [10 data governance](10-security-and-governance.md).

| Class | Examples | Rule |
| --- | --- | --- |
| `public` | published reports | broadly viewable within tenant |
| `internal` | schedules, WBS, general docs | role + scope required |
| `confidential` | pricing, bids, contracts | explicit classification grant |
| `restricted` | PII, financials | grant + audit-logged access; not in lower envs |

## RAG must enforce authorization *before* the model sees content

Critical, easy-to-miss failure mode: retrieval (vector + keyword) can surface
chunks the user isn't allowed to see, and the LLM will happily summarize them —
a data leak through RAG. Enforcement:

1. **Filter at query time** — the vector/keyword search is constrained by the
   caller's `tenant_id`, resource scopes, and classification grants (a `WHERE`
   on the pgvector query, backed by RLS).
2. **Re-check post-retrieval** — drop any chunk whose classification the caller
   lacks before it enters the prompt (belt-and-suspenders / two-layer).
3. **Cite only permitted sources** in the answer.

## Connect → Syncify authorization flow

- Connect calls the Syncify **API layer** with a **managed identity / Entra
  workload identity** (no shared key), propagating tenant + user context.
- Syncify enforces its **own** least-privilege on top — Connect's identity can
  only reach the endpoints/data it's granted, never direct SQL.
- Net: least privilege at both ends; a compromised Connect process cannot roam
  Syncify.

## Reuse vs build

Evaluate reusing Syncify's existing auth/authz (Jay's work) as plug-and-play
before building fresh — [open question C-3](13-decisions-and-next-steps.md).

## Open decisions (Colin / Berkay)

| # | Decision |
| --- | --- |
| 1 | Isolation model per tenant tier (RLS default; who gets schema/DB-per-tenant?) |
| 2 | Exact claim/token shape carrying tenant + scopes + classification grants from Connect → Syncify |
| 3 | Reuse Syncify auth vs build fresh |
| 4 | End-customer identity: Entra External ID / per-tenant IdP federation? |
| 5 | Per-tenant URL routing: Front Door + host rules + wildcard/SNI certs (not yet in the diagrams) |
