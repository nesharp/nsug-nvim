local M = {}

local utils = require("nsug.utils")

M._registered = false

local function notify_status(lines)
  vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "nsug status" })
end

function M.setup()
  if M._registered then
    return
  end

  if not (vim.api and vim.api.nvim_create_user_command) then
    utils.debug("user command API unavailable; skipping nsug command registration")
    return
  end

  vim.api.nvim_create_user_command("NsugStart", function()
    require("nsug").start()
  end, { desc = "Start nsug server" })

  vim.api.nvim_create_user_command("NsugInstallServer", function()
    require("nsug").install_server()
  end, { desc = "Download and cache nsug server" })

  vim.api.nvim_create_user_command("NsugStop", function()
    require("nsug").stop()
  end, { desc = "Stop nsug client session" })

  vim.api.nvim_create_user_command("NsugRestart", function()
    require("nsug").restart()
  end, { desc = "Restart nsug client session" })

  vim.api.nvim_create_user_command("NsugStatus", function()
    local status = require("nsug").status()
    local lines = {
      "server: " .. (status.server_ready and "ready" or "not ready"),
      "mode: " .. (status.server_mode or "unknown") .. (status.managed_server and " (managed)" or ""),
      "endpoint: " .. (status.base_url or "not configured"),
      "binary: " .. (status.server_bin or "not resolved"),
      "trigger: " .. (status.trigger_enabled and "enabled" or "disabled"),
      "cache: " .. (status.cache_enabled and "on" or "off") .. " (" .. tostring(status.cache_entries) .. " entries)",
      "indexed files: " .. tostring(status.indexed_files_count),
      "buffer: " .. (status.current_filetype or "") .. " " .. (status.current_filepath or "[No Name]"),
      "workspace: " .. (status.workspace_root or "none"),
    }

    if status.pending_request then
      table.insert(lines, "request: pending")
    end

    if status.ghost_visible then
      table.insert(lines, "ghost text: visible")
    end

    if status.last_error then
      table.insert(lines, "last error: " .. status.last_error)
    end

    notify_status(lines)
  end, { desc = "Show nsug status" })

  vim.api.nvim_create_user_command("NsugClearCache", function()
    require("nsug").clear_cache()
  end, { desc = "Clear nsug caches" })

  vim.api.nvim_create_user_command("NsugIndexCurrentFile", function()
    require("nsug").index_current_file()
  end, { desc = "Index current file with nsug" })

  M._registered = true
  utils.debug("nsug commands registered")
end

return M
