# Azure Resources Checklist

Create these under the correct company subscription. Region: **eastus** unless quota forces otherwise.

## Naming

| Type | Pattern | Example |
|------|---------|---------|
| Resource group | `rg-{company}-ai-{env}` | `rg-syncify-ai-dev` |
| Speech | `spch-{company}-eus-{env}` | `spch-syncify-eus-dev` |
| Foundry / Azure OpenAI | `oai-{company}-eus-{env}` | `oai-syncify-eus-dev` |
| Key Vault | `kv-{company}-ai-{env}` | `kv-syncify-ai-dev` |

**Tags on every resource:** `Company` (`Syncify` \| `Accurise`), `Environment` (`dev` \| `prod`), `Owner` (`Andrew` or agreed), `ManagedBy=AzureAI`.

## Syncify company (Syncify + Connect)

| # | Env | Resource | Purpose | Status |
|---|-----|----------|---------|--------|
| S1 | Dev | RG `rg-syncify-ai-dev` | Container for AI resources | |
| S2 | Dev | Speech `spch-syncify-eus-dev` | Connect transcription | |
| S3 | Dev | Foundry / OpenAI `oai-syncify-eus-dev` | LLM + embeddings for Connect (and later Syncify) | |
| S4 | Dev | Key Vault `kv-syncify-ai-dev` | Secrets for Connect / Syncify app hosts | |
| S5 | Dev | Model deployments | Chat + embeddings (names TBD on call) | |
| S6 | Prod | Same set with `-prod` names | Production | |

## Accurise company (Insight)

| # | Env | Resource | Purpose | Status |
|---|-----|----------|---------|--------|
| A1 | Dev | RG `rg-accurise-ai-dev` | Container for AI resources | |
| A2 | Dev | Speech `spch-accurise-eus-dev` | Insight transcription | |
| A3 | Dev | Foundry / OpenAI `oai-accurise-eus-dev` | LLM for Insight | |
| A4 | Dev | Key Vault `kv-accurise-ai-dev` | Secrets for Insight app host | |
| A5 | Dev | Model deployments | Chat + embeddings | |
| A6 | Prod | Same set with `-prod` names | Production | |

## Portal shortcuts

- Speech: [Cognitive Services Speech](https://portal.azure.com/#view/Microsoft_Azure_Marketplace/GalleryItemDetailsBladeNopdl/id/Microsoft.CognitiveServicesSpeechServices)
- Foundry: [Azure AI Foundry](https://portal.azure.com/#view/Microsoft_Azure_Marketplace/GalleryItemDetailsBladeNopdl/id/Microsoft.CognitiveServicesAIFoundry)
- Speech REST: https://learn.microsoft.com/en-us/azure/ai-services/speech-service/rest-speech-to-text
- Foundry API: https://ai.azure.com/api-reference/

## Day-1 create order

1. Confirm subscription IDs (Syncify hosting vs Accurise).
2. Create Dev RGs + Speech in both companies (unblocks Connect + Insight).
3. Create Dev Foundry + chat/embeddings deployments in both companies.
4. Create Key Vaults; store keys; grant app hosts access (see [03-identity-and-keys.md](03-identity-and-keys.md)).
5. Prod + Private Endpoints after Dev smoke-tests.

## Env vars apps expect

| Variable | Set from |
|----------|----------|
| `AZURE_SPEECH_KEY` | Speech resource key (or Key Vault ref) |
| `AZURE_SPEECH_REGION` | `eastus` |
| `AZURE_SPEECH_LOCALE` | Insight only — `en-US` |
| `AZURE_FOUNDRY_KEY` | Foundry / OpenAI key (or Key Vault ref) |
| Foundry endpoint + deployment names | Document when created; wire into apps after Dev is live |

Do not put real keys in this repo.
