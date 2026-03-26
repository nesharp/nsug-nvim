# AGENTS.md — nsug-nvim

## Project Overview

**nsug** (Neovim Suggestion) is a Cursor-like autocomplete plugin for Neovim with local RAG capabilities. The project is split into two components:

1. **nsug-server** (Rust backend) — standalone server handling indexing, search, and LLM completion
2. **nsug-nvim** (Lua plugin) — Neovim plugin for ghost text rendering and user interaction

> **Architecture note**: The server is designed to be editor-agnostic, but initial development targets **Neovim only**.

---

## Tech Stack

| Component | Language | Key Dependencies |
|-----------|----------|------------------|
| nsug-server | Rust | tree-sitter, SQLite, usearch/hnswlib, reqwest |
| nsug-nvim | Lua | Neovim 0.8+ (extmarks API) |

---

## Directory Structure

```
nsug-nvim/
├── PLAN.md              # This project's development plan
├── AGENTS.md            # This file — agent instructions
├── lua/                 # nsug-nvim (Lua plugin)
│   └── nsug/
│       ├── init.lua     # Plugin setup
│       ├── client.lua   # HTTP/Unix socket client to server
│       ├── ghost.lua    # Ghost text rendering (extmarks)
│       ├── trigger.lua  # Event handling & debounce
│       └── config.lua   # User configuration
└── doc/                 # Vimdoc documentation
    └── nsug.txt

../nsug-server/
├── Cargo.toml
└── src/
    ├── main.rs          # HTTP server entry point
    ├── indexer.rs       # Project indexing (tree-sitter, embeddings)
    ├── storage.rs       # SQLite + vector DB
    ├── retriever.rs     # BM25 + vector hybrid search
    ├── completer.rs     # FIM prompt construction + LLM integration
    └── watcher.rs       # File watcher for incremental indexing
```

---

## Development Conventions

### Rust (nsug-server)
- Follow standard Rust conventions (rustfmt, clippy)
- Use `tokio` for async runtime
- Error handling: `anyhow` for application code, `thiserror` for library code
- Logging: `tracing` crate

### Lua (nsug-nvim)
- Follow Neovim Lua conventions (luacheck compatible)
- Module structure: `lua/nsug/` with `init.lua` as entry point
- All user-facing keymaps should be configurable
- Use `vim.defer_fn` for async operations within Neovim

### Commit Messages
- Use conventional commits: `feat:`, `fix:`, `refactor:`, `docs:`
- Prefix with component: `server:` or `nvim:`
- Example: `server: add tree-sitter chunking for Python files`

---

## Key Technical Decisions

1. **FIM Format**: Use the Fill-in-the-Middle prompt format for completions (prefix + suffix → middle)
2. **Hybrid Search**: Combine BM25 (lexical) with vector embeddings (semantic) for retrieval
3. **Semantic Chunking**: Use tree-sitter AST to split code into meaningful blocks
4. **Ghost Text**: Use Neovim's extmarks API with `virt_text` for inline suggestions

---

## Agent Instructions

When working on this project:

1. **Server work** (`../nsug-server/`): Rust code — run `cargo check`, `cargo clippy`, `cargo test`
2. **Plugin work** (`lua/`): Lua code — run `luacheck lua/` if available, test with Neovim
3. **Documentation** (`doc/`): Vimdoc format for Neovim help files

### Do NOT:
- Commit secrets or API keys
- Break the server↔plugin contract without updating both sides
- Use blocking calls in Neovim's main thread (always async)

---

## Syncing the Plugin to nvim-dev

After **every** change to any file under `lua/nsug/`, sync the plugin to the dev Neovim config:

```bash
cp lua/nsug/config.lua  ~/.config/nvim-dev/lua/nsug/config.lua
cp lua/nsug/ghost.lua   ~/.config/nvim-dev/lua/nsug/ghost.lua
cp lua/nsug/trigger.lua ~/.config/nvim-dev/lua/nsug/trigger.lua
cp lua/nsug/client.lua  ~/.config/nvim-dev/lua/nsug/client.lua
cp lua/nsug/init.lua    ~/.config/nvim-dev/lua/nsug/init.lua
```

Or as a one-liner:

```bash
cp lua/nsug/*.lua ~/.config/nvim-dev/lua/nsug/
```

The dev config lives at `~/.config/nvim-dev/` and is launched with:

```bash
NVIM_APPNAME=nvim-dev nvim
```

> **Important**: `~/.config/nvim-dev/init.lua` holds the test setup (dummy_mode, keymaps, etc.).
> Do NOT overwrite it with `init.lua` from the plugin root — only sync files under `lua/nsug/`.
