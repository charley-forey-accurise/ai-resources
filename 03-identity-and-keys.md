# 03 — Identity &amp; Secrets

Governing principle (from the meeting): **passwordless everywhere, Key Vault for
everything, no secrets in env/system variables.** Full governance context in
[10](10-security-and-governance.md); this doc is the concrete identity + secret map.

## Rules

1. **Managed identity + RBAC first.** The VM's system-assigned identity
   authenticates to Azure services with Entra tokens — no keys.
2. **Key Vault for all secrets.** Anything that *must* be a secret (external
   third-party keys, JWT signing) lives in `con-kv-e2-*` and is read at runtime.
   **Zero** secrets in env vars or system variables.
3. **No cross-subscription secrets.** `connect` secrets never enter `syncify` or
   `insight`, and vice versa.
4. **PIM / JIT for humans.** No standing owner/contributor — activate per day with
   justification (Entra P2 + PIM).
5. **Never** put keys in chat, tickets, or this repo.

## Managed-identity RBAC (VM system-assigned identity)

| Target | Role |
| --- | --- |
| AI Foundry (`con-aif-e2-*`) | Cognitive Services User |
| Speech (`con-spch-e2-*`) | Cognitive Services User |
| Document Intelligence (`con-di-e2-*`) | Cognitive Services User |
| AI Search (`con-srch-e2-*`) | Search Index Data Contributor |
| Storage (`constg*`) | Storage Blob Data Contributor |
| Key Vault (`con-kv-e2-*`) | Key Vault Secrets User |

## Connect → Syncify

Authenticate with a **managed identity / Entra workload-identity federation**, not
a shared API key. API layer only, least privilege, never direct SQL. Auth/authz
flow (org → user → resource → document-classification) to be worked out with
Colin — [open question C-2](13-decisions-and-next-steps.md).

## Secret map — `con-kv-e2-{env}`

Only secrets that cannot be replaced by managed identity belong here.

| Secret | Source | Consumer |
| --- | --- | --- |
| `graph-client-secret` | Entra app `da3866a0…` | OneDrive vectorization (until app-only MI) |
| `syncify-*` | Syncify service credentials | Connect→Syncify (until MI federation live) |
| `jwt-signing-key` | generated | Connect auth |
| `sendgrid-key` | SendGrid | Email |
| `azure-*-key` | Foundry/Speech/DI *(fallback only)* | Used only if MI unavailable |

Azure AI keys are a **fallback**, not the primary path — managed identity is
primary (rule 1). If a key is used, it lives in Key Vault, referenced, never
inlined.

## Immediate actions

- **Refactor** the current `.env` / system-variable config to Key Vault
  references read via managed identity.
- **Rotate + delete** the leaked test keys in `.env.bak.consolidate-test`
  (live-looking Anthropic / Speech / Voyage values).
- Local dev: developers use their own Entra identity (via PIM) against dev
  resources — never prod keys, never shared secrets.
