# Contributing

Thanks for helping improve `nsug`.

## Before You Start

- Open an issue or discussion for large changes before investing heavy work.
- Keep changes focused and avoid mixing refactors with feature work.
- Do not commit secrets, local config files, prompt dumps, or generated runtime
  data.

## Local Setup

Plugin repo:

```bash
git clone https://github.com/nesharp/nsug-nvim.git
cd nsug-nvim
```

Server repo:

```bash
git clone https://github.com/nesharp/nsug-server.git ../nsug-server
```

## Checks

Plugin checks:

```bash
nvim --headless -u NONE "+lua package.path = package.path .. ';./?.lua;./?/init.lua'; local ok = require('lua.tests.run_tests').run_all_tests(); vim.cmd(ok and 'qa!' or 'cquit 1')"
```

Server checks:

```bash
cd ../nsug-server
cargo check
cargo test
cargo clippy --all-targets --all-features -- -D warnings
```

## Development Notes

- Keep the server and plugin contracts aligned.
- Prefer local-only defaults and document any change that affects security,
  privacy, networking, or data retention.
- If you change files under `lua/nsug/`, sync them to `~/.config/nvim-dev/lua/nsug/`.

## Pull Requests

- Describe what changed and why.
- Mention test coverage and any manual verification.
- Call out breaking changes, security implications, and doc updates.
