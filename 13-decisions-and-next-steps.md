# 13 — Decisions &amp; Next Steps

Decision log and action items from the **2026-07-27** working session with Andrew
Bilukha (infrastructure), Charley Forey, Dylan, and Jay. This is the source of
truth for *what we agreed*, *what is still open*, and *what happens next*. Every
other doc in this repo is downstream of this one.

Legend: ✅ decided · 🔶 proposed (confirm) · ❓ open (needs an owner/answer)

---

## A. Decisions locked in the meeting

| # | Decision | Detail |
| --- | --- | --- |
| ✅ 1 | **Connect gets its own subscription** | Peeled out of Syncify. Three lines of business, each its own subscription: `syncify`, `insight`, `connect`. Connect is what this team builds. |
| ✅ 2 | **Region = East US 2** | East US is capacity-constrained (confirmed by Microsoft last week). All new resources land in East US 2 (`e2`). |
| ✅ 3 | **Four environments per line of business** | `prd`, `uat`, `qa`, `dev`. Resource-group-per-environment, hard separation. Build `dev` → `qa` → `uat` → `prd`. |
| ✅ 4 | **AI Foundry: 1 prod + 1 shared non-prod** | Non-prod Foundry is shared across dev/qa/uat, separated by **projects** — not three separate Foundries. |
| ✅ 5 | **Key Vault mandatory; no secrets in env vars** | Secrets in plain system/env variables are a SOC 2 non-starter. Integrate Key Vault *as we code*, from the start. |
| ✅ 6 | **Managed identities everywhere; passwordless** | No API keys anywhere we can avoid them — VM→Azure services and Connect→Syncify. Keys mean rotation debt and outages. |
| ✅ 7 | **Connect ↔ Syncify only through the API layer** | Never direct SQL against Syncify. Colin builds the endpoints Connect needs. Syncify is live — do not destabilize it. |
| ✅ 8 | **No public IPs at launch** | VMs private-only, private endpoints. Nothing exposed to the internet at the start. |
| ✅ 9 | **SOC 2 compliant out of the gate** | Least privilege (PIM/JIT), Key Vault, audit logging, BAAs for any external data processor, network isolation. Not retrofitted later. |
| ✅ 10 | **Cost tracking via `cost center` tag** | Lowercase `cost center` tag on all resources/projects: `syncify` \| `insight` \| `connect`. Plus subscription-level drill-down. |
| ✅ 11 | **Delete the stray sandbox subscription** | Andrew is removing the accidental "subscription one". Sandbox resources can go too. |
| ✅ 12 | **PIM / just-in-time admin access** | Entra P2 + PIM. Activate contributor/owner per day (≈10h), with justification; standing owner access is being pulled at end of week. |

---

## B. Proposed — confirm at the next session

| # | Proposal | Why / trade-off |
| --- | --- | --- |
| 🔶 1 | **Hub-and-spoke network topology** | Hub VNet for shared egress/DNS/VPN; one spoke VNet per environment, peered to the hub. Scales cleanly and is the Azure reference pattern. See [09](09-network-topology.md). |
| 🔶 2 | **Address plan** (non-overlapping /22 per env) | Pre-allocated so future VNet peering never collides. See [09](09-network-topology.md#address-plan). |
| 🔶 3 | **VM: Ubuntu, separate OS + data disks** | `Standard_B4as_v2` for dev; OS disk and data disk split so data survives VM reprovision. Scale SKU up for prod. See [02](02-azure-resources-checklist.md). |
| 🔶 4 | **Keep-data-in-Azure for embeddings/reranking** | Foundry has no reranker and weaker multimodal embeddings than Voyage. Prefer Azure AI Search semantic ranker (in-Azure, no BAA); if we go external (Voyage) we need a **BAA** + security layer. See [10](10-security-and-governance.md#external-processors--baa) and [08](08-models-and-capacity.md). |
| 🔶 5 | **Terraform for all infra; GitHub Actions for CI/CD** | Declarative, no drift across envs, dedicated pipeline. Manual-build the first VNet to learn, then automate. See [12](12-cicd-and-iac.md). |
| 🔶 6 | **Naming + tagging standard** | `<biz>-<purpose>-<type>-<region>-<env>[-NN]`. See [11](11-naming-and-tagging.md). |
| 🔶 7 | **Azure Document Intelligence for OCR** | Native Azure OCR/layout for scanned PDFs, Word, Excel — keeps document data in Azure. Complements the vision model. |

---

## C. Open questions — need an owner / an answer

| # | Question | Owner |
| --- | --- | --- |
| ❓ 1 | Are we touching Syncify now, or building Connect free-standing first? | Berkay |
| ❓ 2 | Exact Connect→Syncify authz flow: how do org / user / resource / document-classification permissions propagate from Connect's API layer to Syncify at least privilege? | Colin + Charley |
| ❓ 3 | Reuse Syncify's existing auth/authz (Jay's work) as plug-and-play in Connect, or build fresh? | Jay + Charley |
| ❓ 4 | Embedding/reranker final call: Azure AI Search semantic ranker vs external Voyage (with BAA) vs self-hosted OSS in an Azure microservice. | Charley + Jay |
| ❓ 5 | Move deployment off Tailscale/custom bus onto GitHub Actions now, or after MVP? | Team + incoming DevOps hire (mid-Aug) |
| ❓ 6 | External exposure model: per-tenant URLs (`netflix.connect.accurise.com`) and/or VPN for internal-only surfaces. | Charley + Colin |
| ❓ 7 | Do we adopt an APIM GenAI gateway for token rate-limiting / cost control / central AI logging? | Charley |

---

## D. What must happen next — the plan of attack

Andrew's sequence: **networking first, everything else hangs off it.**

1. **Draw it on paper, then in draw.io.** Full team working session — logical
   diagram → network diagram. Canonical `.drawio` lives in this repo under
   [`diagrams/`](diagrams/). ← this repo now contains the first draft.
2. **Verify against *current* Azure, not model training.** Plug in Azure MCP,
   Terraform MCP, and Microsoft Learn docs. Foundry/Terraform/Document
   Intelligence move weekly; confirm every SKU, model, region, and quota at build
   time. Every "🔶/verify" flag in these docs means *check before provisioning*.
3. **Stand up `dev` first, manually, for the first VNet** (learning), then hand
   the rest to Terraform so there's no drift.
4. **Refactor secrets into Key Vault** before any more code ships with env-var
   secrets (and rotate the leaked test keys — see [10](10-security-and-governance.md#secrets)).
5. **Torture the design with AI.** Adversarially review: where are the weak
   points, what's missing, what won't scale. Then bring it back to Andrew to
   pressure-test with enterprise eyes.

> Andrew is publishing the full meeting transcript (Word). This doc is our
> distilled, actionable version of it.
