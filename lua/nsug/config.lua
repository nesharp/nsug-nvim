local M = {}

local version = require("nsug.version")

M.defaults = {
  server = {
    host = "127.0.0.1",
    port = 9123,
    auto_start = true,
    mode = "auto",
    bin = nil,
    cmd = nil,
    args = {},
    version = version.server,
    install_dir = nil,
    startup_timeout_ms = 10000,
    healthcheck_interval_ms = 250,
    healthcheck_retries = 20,
    download_timeout_ms = 60000,
    release = {
      repo = "nesharp/nsug-nvim",
      tag = nil,
      asset_prefix = "nsug-server",
      checksum_asset = nil,
      download_base_url = nil,
    },
  },
  trigger = {
    debounce_ms = 150,
    enabled = true,
    filetypes = {},
    max_lines = 1000,
  },
  ui = {
    highlight_group = "Comment",
    accept_key = "<Tab>",
    accept_word_key = "<C-]>",
    dismiss_key = "<Esc>",
  },
  cache = {
    enabled = true,
    ttl_ms = 30000,
  },
  debug = false,
  
  
}

M.options = {}

function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", {}, M.defaults, opts or {})
end

return M
