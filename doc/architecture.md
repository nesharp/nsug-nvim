# nsug Architecture

This document describes the current high-level shape of `nsug`.

## Overview

`nsug` is split into two cooperating parts:

- `lua/nsug/` handles editor events, ghost text, and HTTP calls from Neovim
- `../nsug-server/` resolves workspaces, indexes files, retrieves context, and generates completions through an adapter

At runtime the plugin sends `POST /index` and `POST /complete` requests to the Rust server running on `127.0.0.1:9123` by default.

## Main components

### Neovim side

- `lua/nsug/init.lua` wires the plugin modules together
- `lua/nsug/trigger.lua` decides when to request completions
- `lua/nsug/client.lua` talks to the server and manages the background daemon
- `lua/nsug/ghost.lua` renders inline suggestions
- `lua/nsug/config.lua` stores user-facing options

### Server side

- `../nsug-server/src/main.rs` boots the HTTP server and selects the adapter mode
- `../nsug-server/src/application/completion_service.rs` decides when retrieval should run
- `../nsug-server/src/application/workspace_manager.rs` owns per-workspace services and background jobs
- `../nsug-server/src/infrastructure/indexer.rs` chunks source files with tree-sitter and fallback parsing
- `../nsug-server/src/infrastructure/retrieval/retriever.rs` builds recent, lexical, symbol, and semantic context
- `../nsug-server/src/infrastructure/prompts/mod.rs` formats prompts for different model families
- `../nsug-server/src/infrastructure/adapters/local/mod.rs` calls a local OpenAI-compatible completions endpoint
- `../nsug-server/src/infrastructure/adapters/cursor/mod.rs` handles the Cursor-backed adapter path

## Request flow

### Completion request

```text
Neovim insert-mode event
  -> trigger module decides to request completion
  -> client sends POST /complete
  -> CompletionService classifies the request
  -> WorkspaceManager resolves the workspace
  -> HybridRetriever gathers recent and retrieved context
  -> adapter builds a prompt and calls the model endpoint
  -> response returns to Neovim ghost text renderer
```

### Index request

```text
file open/change
  -> client sends POST /index
  -> WorkspaceManager resolves or creates workspace services
  -> TreeSitterIndexer chunks the file
  -> storage updates metadata, chunks, and embeddings
```

## Workspace model

The server creates services per detected workspace root.

- roots are inferred from `.git` or common project markers
- per-workspace SQLite data lives under `~/.nsug/workspaces/` by default
- each workspace gets its own retriever, indexer, LSP manager, and file watcher
- background indexing starts when a workspace is first touched

## Retrieval strategy

The retriever builds completion context from several sources:

- recent files from the editor request
- lexical BM25 search over indexed chunks
- symbol search over extracted names
- embedding-based semantic search
- reciprocal-rank style merging and ranking

This keeps short inline completions cheap while still allowing broader workspace recall when the prefix contains useful signals.

## Chunking and indexing

`TreeSitterIndexer` currently understands these languages directly:

- Rust
- Python
- JavaScript
- TypeScript
- TSX
- Lua

It extracts functions, methods, classes, structs, enums, and imports when possible, then stores chunk metadata and content hashes for incremental updates.

## Prompt building

Prompt builders are selected by model family and currently include:

- Gemma
- Llama
- DeepSeek
- Qwen
- Mistral
- Generic fallback

Each builder trims prefix and suffix context, appends retrieved chunks, and emits the right FIM tokens for the target model family.

## Adapter modes

### Local adapter

- default mode
- uses retrieval, indexing, LSP context, and prompt builders
- reads config from `~/.config/nsug/config.json`

### Cursor adapter

- enabled with `--adapter cursor`
- bypasses local indexing and retrieval services
- forwards completion requests through the Cursor integration layer
