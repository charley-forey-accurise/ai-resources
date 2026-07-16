# Identity and Keys

## Rules

1. **No cross-company keys.** Syncify Azure secrets never go into Insight. Accurise Azure secrets never go into Connect or Syncify.
2. **Shared per company/env, not per product and not per Connect org.** One Speech + one Foundry resource serve all apps in that company/env.
3. Prefer **Managed Identity** + RBAC on the Cognitive / Foundry resource where the host supports it.
4. Fallback: store keys in **Key Vault**; inject via app settings / Key Vault references.
5. **Never** put keys in chat, tickets, or this folder.

## Secret map

### Syncify company (`kv-syncify-ai-{env}`)

| Secret name (suggested) | Value source | Consumer |
|-------------------------|--------------|----------|
| `azure-speech-key` | `spch-syncify-eus-{env}` | Connect |
| `azure-speech-region` | `eastus` | Connect |
| `azure-foundry-key` | `oai-syncify-eus-{env}` | Connect; Syncify later |
| `azure-foundry-endpoint` | Foundry / OpenAI endpoint URL | Connect; Syncify later |

### Accurise company (`kv-accurise-ai-{env}`)

| Secret name (suggested) | Value source | Consumer |
|-------------------------|--------------|----------|
| `azure-speech-key` | `spch-accurise-eus-{env}` | Insight |
| `azure-speech-region` | `eastus` | Insight |
| `azure-speech-locale` | `en-US` | Insight |
| `azure-foundry-key` | `oai-accurise-eus-{env}` | Insight |
| `azure-foundry-endpoint` | Foundry / OpenAI endpoint URL | Insight |

App env names (what code reads today): see [04-product-consumers.md](04-product-consumers.md).

## RBAC (minimum)

| Who / what | Role |
|------------|------|
| Andrew (provisioning) | Contributor on AI resource groups |
| App host identity (Connect / Syncify) | Key Vault Secrets User on Syncify AI vault; Cognitive Services User on Syncify Speech/Foundry if using MI |
| App host identity (Insight) | Key Vault Secrets User on Accurise AI vault; Cognitive Services User on Accurise Speech/Foundry if using MI |
| Developers needing local Dev | Temporary Key Vault access or Dev-only secrets via secure channel — not Prod keys |

## Rotation

- Speech and Foundry each expose two keys. Rotate by promoting Key2 → apps, then regenerating Key1 (or reverse).
- Rotate on incident or on an agreed cadence; update Key Vault first, then recycle app hosts.
- After rotation, confirm Connect/Insight transcription smoke-test still passes.
