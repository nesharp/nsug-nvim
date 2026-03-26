local M = {}

local commands = require("nsug.commands")
local config = require("nsug.config")
local client = require("nsug.client")
local ghost = require("nsug.ghost")
local recent = require("nsug.recent")
local trigger = require("nsug.trigger")
local utils = require("nsug.utils")

function M.setup(opts)
  config.setup(opts)
  utils.log_state("setup options", config.options)

  client.setup(config.options.server)
  ghost.setup(config.options.ui)
  recent.setup()
  trigger.setup(config.options.trigger)
  commands.setup()
end

function M.start()
  local started = client.start_server()
  if started then
    return true
  end

  utils.warn("failed to start nsug server")
  return false
end

function M.stop()
  if trigger.cancel_pending then
    trigger.cancel_pending()
  end
  ghost.clear()
  client.stop_server()
  utils.info("nsug stopped")
end

function M.restart()
  if trigger.cancel_pending then
    trigger.cancel_pending()
  end
  ghost.clear()
  client.reset()

  local started = M.start()
  if started then
    utils.info("nsug client restarted")
  end

  return started
end

function M.clear_cache()
  if trigger.clear_cache then
    trigger.clear_cache()
  end

  if client.clear_index_cache then
    client.clear_index_cache()
  end

  utils.info("nsug caches cleared")
end

function M.status()
  local client_status = client.status()
  local trigger_status = trigger.status()
  local current_filepath = vim.api.nvim_buf_get_name(0)
  local workspace_root = nil

  if current_filepath ~= "" then
    workspace_root = utils.get_workspace_root(current_filepath)
  end

  return {
    configured = next(config.options) ~= nil,
    trigger_enabled = config.options.trigger and config.options.trigger.enabled or false,
    cache_enabled = config.options.cache and config.options.cache.enabled or false,
    server_ready = client_status.server_ready,
    server_job_id = client_status.server_job_id,
    server_mode = client_status.server_mode,
    managed_server = client_status.managed_server,
    server_bin = client_status.server_bin,
    last_error = client_status.last_error,
    base_url = client_status.base_url,
    pending_request = client_status.pending_request,
    indexed_files_count = client_status.indexed_files_count,
    debounce_ms = trigger_status.debounce_ms,
    timer_active = trigger_status.timer_active,
    cache_entries = trigger_status.cache_entries,
    ghost_visible = ghost.current_text ~= nil,
    current_filepath = current_filepath ~= "" and current_filepath or nil,
    current_filetype = vim.bo.filetype,
    workspace_root = workspace_root,
  }
end

function M.index_current_file()
  local buf = vim.api.nvim_get_current_buf()
  local filepath = vim.api.nvim_buf_get_name(buf)

  if filepath == "" then
    utils.warn("save the current buffer before indexing")
    return false
  end

  if vim.bo[buf].buftype ~= "" then
    utils.warn("current buffer is not a normal file")
    return false
  end

  if vim.fn.filereadable(filepath) ~= 1 then
    utils.warn("current file is not readable")
    return false
  end

  local workspace_root = utils.get_workspace_root(filepath)
  client.index_file(filepath, workspace_root)
  utils.info("index requested for current file")
  return true
end

function M.install_server()
  return client.install_server_binary()
end

return M
