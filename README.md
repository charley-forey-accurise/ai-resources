# Azure AI &amp; Platform Architecture — Accurise / Syncify / Connect

**Audience:** Andrew (infrastructure) + the Connect build team (Charley, Dylan, Jay)
**Owner:** Charley Forey
**Status:** Definitive draft following the **2026-07-27** working session — to be
pressure-tested with AI and with Andrew's enterprise review, then built.

> Start with **[13 — Decisions &amp; Next Steps](13-decisions-and-next-steps.md)**:
> it captures what we agreed in the meeting, what's still open, and the plan of
> attack. Everything else is downstream of it.

---

## The architecture in one screen

- **Three lines of business, three subscriptions:** `syncify`, `insight`,
  **`connect`** (peeled into its own subscription — what this team builds).
- **Four environments each:** `dev` → `qa` → `uat` → `prd`, resource-group per
  environment, hard-separated. Lower envs cheaper; prod scaled; all mirrors to
  avoid drift.
- **Region: East US 2** (East US is capacity-constrained).
- **Hub-and-spoke network, no public IPs, private endpoints only.** NSG
  default-deny with an explicit flow matrix. → [09](09-network-topology.md)
- **One VM per env** (Ubuntu, split OS/data disks, Docker Compose behind Caddy) →
  Go API + React UI + Postgres/pgvector + pyannote + MCP. Container-native so it
  can move to ACA/AKS later. → [02](02-azure-resources-checklist.md)
- **AI Foundry: 1 prod + 1 shared non-prod** (dev/qa/uat as projects), plus
  Speech, Document Intelligence, and (proposed) AI Search for reranking. →
  [08](08-models-and-capacity.md)
- **SOC 2 from day one:** PIM/JIT access, **Key Vault for all secrets (no env
  vars)**, managed identities everywhere, separate audit log, synthetic data in
  lower envs, data dehydrate/rehydrate. → [10](10-security-and-governance.md)
- **Connect ↔ Syncify via the API layer only**, managed identity, never direct
  SQL — Syncify is live, don't destabilize it.
- **Terraform + GitHub Actions** as the target IaC / delivery path. → [12](12-cicd-and-iac.md)

## Phased build

1. **Design** — finish logical → network diagram (this repo, [`diagrams/`](diagrams/)), verify against current Azure via MCP, torture with AI.
2. **`dev` first** — manual first VNet (learning), then Terraform the rest.
3. **Secrets → Key Vault** before more code ships; rotate leaked test keys.
4. **qa → uat → prd** as mirrors; UAT is the release dress rehearsal.

---

## Documents

| Doc | Purpose |
|-----|---------|
| [13 — Decisions &amp; next steps](13-decisions-and-next-steps.md) | **Read first.** Meeting decisions, open questions, plan of attack |
| [01 — Architecture overview](01-architecture-overview.md) | Subscriptions, environments, cost model |
| [02 — Azure resources checklist](02-azure-resources-checklist.md) | Definitive resource inventory + SKUs + naming |
| [03 — Identity &amp; secrets](03-identity-and-keys.md) | Managed identity, Key Vault, PIM/JIT |
| [04 — Product consumers](04-product-consumers.md) | Apps → config (Key Vault references) |
| [05 — Open questions](05-open-questions.md) | Legacy checklist (superseded by 13) |
| [06 — AI use cases](06-ai-use-cases.md) | The 7 AI capabilities, each with a flow diagram |
| [07 — Architecture diagrams](07-architecture-diagrams.md) | Logical · data-flow · network (Mermaid) |
| [08 — Models &amp; capacity](08-models-and-capacity.md) | Model map · TPM · Foundry projects · reranker/BAA |
| [09 — Network topology](09-network-topology.md) | Hub-spoke, address plan, subnets, flow matrix |
| [10 — Security &amp; governance](10-security-and-governance.md) | SOC 2, PIM, Key Vault, authz, BAA, logging, data lifecycle |
| [11 — Naming &amp; tagging](11-naming-and-tagging.md) | Naming standard + `cost center` tags |
| [12 — CI/CD &amp; IaC](12-cicd-and-iac.md) | Terraform + GitHub Actions direction |
| [14 — Authorization &amp; tenancy](14-authorization-and-tenancy.md) | Tenant isolation model, RBAC, data classification, RAG authz, Connect→Syncify claim flow |
| [`diagrams/`](diagrams/) | **Canonical network diagrams** (PNG): VNet overview · subnet flow &amp; ports · VM runtime — embedded &amp; explained in [09](09-network-topology.md); plus editable `network-topology.drawio` |
| [`terraform/`](terraform/) | Infrastructure-as-code **skeleton** — naming/tags/network/compute/identity, per-env tfvars |

---

## Why this matters

Construction and consulting delivery run on schedules, meetings, and project
documents scattered across recordings, Syncify schedules, RFIs/specs, drawings,
and staff notes. Azure AI Speech and Azure AI Foundry turn that material into
**searchable, actionable intelligence inside the products teams already use**.
Speech handles audio → text; Foundry handles reasoning, embeddings, chat, OCR
(Document Intelligence), and tool-using agents. Doing it SOC 2-compliant and
network-isolated from the start is what lets us scale it to real customers
without rebuilding.
