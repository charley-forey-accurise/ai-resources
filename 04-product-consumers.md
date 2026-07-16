# Product Consumers

| Product | Company | Azure AI now | Azure AI next | Env vars (code today) | Notes |
|---------|---------|--------------|---------------|----------------------|--------|
| **Connect** | Syncify | Speech transcription | Foundry for summaries, embeddings, agents | `AZURE_SPEECH_KEY`, `AZURE_SPEECH_REGION` | Unset Speech key → mock transcripts in Dev. |
| **Insight** | Accurise | Speech transcription + diarization | Foundry for digests / automations | `AZURE_SPEECH_KEY`, `AZURE_SPEECH_REGION`, `AZURE_SPEECH_LOCALE` | Locale default `en-US`. |
| **Syncify** | Syncify | None | Foundry for agentic / staff workflows | — | No Speech Day 1. Same Syncify-company Foundry as Connect when ready. |

## Foundry env (to wire after provision)

Apps will need Foundry/OpenAI endpoint, key (or MI), and deployment names. Working names for handoff:

| Variable (proposed) | Purpose |
|---------------------|---------|
| `AZURE_FOUNDRY_KEY` | API key if not using Managed Identity |
| `AZURE_FOUNDRY_ENDPOINT` | Resource endpoint URL |
| Chat / embeddings deployment names | Set when models are deployed; document in checklist |

Confirm exact variable names with engineering when Foundry Dev is live.
