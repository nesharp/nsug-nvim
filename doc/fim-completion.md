# FIM Completion Flow

This document summarizes how `nsug` builds fill-in-the-middle prompts for the
local adapter.

## Goal

The local adapter takes three inputs:

- the current file around the cursor
- retrieved context from the workspace
- the selected model family

It then produces a prompt shaped for a plain completions endpoint.

## Request path

```text
CompletionRequest
  -> CompletionService
  -> retrieved chunks + recent context
  -> LocalAdapter
  -> PromptBuilder
  -> /v1/completions endpoint
```

## Context sources

The prompt can include several kinds of context before the FIM tokens:

- recent-file summaries built from `request.recent_files`
- retrieved chunks from lexical, symbol, and embedding search
- current file path marker
- trimmed prefix and suffix around the cursor

## Model-family builders

Prompt builder selection comes from the configured model name.

| Family | Prompt markers |
| --- | --- |
| Gemma | `<|fim_prefix|>`, `<|fim_suffix|>`, `<|fim_middle|>` |
| Llama | `<PRE>`, `<SUF>`, `<MID>` |
| DeepSeek | `<｜fim▁begin｜>`, `<｜fim▁hole｜>`, `<｜fim▁end｜>` |
| Qwen | `<|fim_prefix|>`, `<|fim_suffix|>`, `<|fim_middle|>` |
| Mistral | `[PREFIX]`, `[SUFFIX]`, `[MIDDLE]` |
| Generic | simple prefix/context fallback |

## Prompt shape

The exact wrapper varies by builder, but the structure is conceptually:

```text
context chunk 1
context chunk 2
...
current file marker
FIM prefix token
trimmed prefix
FIM suffix token
trimmed suffix
FIM middle token
```

## Token budgeting

Prompt builders trim the current file before sending it to the model.

- prefix is trimmed to keep the most relevant recent code near the cursor
- suffix is trimmed separately with a smaller budget
- only a limited number of context chunks are included

The concrete trimming helpers live in `../nsug-server/src/infrastructure/completion/token_budget.rs`.

## Local adapter configuration

The local adapter is configured through `~/.config/nsug/config.json` or env vars.

Important fields:

```json
{
  "llm": {
    "api_url": "http://localhost:1234/v1/completions",
    "model": "codegemma-7b",
    "temperature": 0.2,
    "max_new_tokens": 128,
    "top_p": 0.9,
    "prompt_format": null
  }
}
```

Related environment variables:

- `LLM_API_URL`
- `LLM_MODEL`
- `OPENAI_API_KEY`
- `PROMPT_FORMAT`

## Minimal example

```text
// file:src/utils/math.ts
export function sum(a, b) {
  return a + b
}

// current file:src/app.ts
<|fim_prefix|>const total = su<|fim_suffix|>m(1, 2)
<|fim_middle|>
```

The model should fill the gap between prefix and suffix rather than continue
from the end of the prompt like a plain left-to-right completion.

## Notes

- local mode is the only mode that uses the FIM prompt builders
- retrieval can be skipped for some short or declaration-like prefixes
- LSP context is resolved by the workspace manager and can be supplied to the local adapter during completion
