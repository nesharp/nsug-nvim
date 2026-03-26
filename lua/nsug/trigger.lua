local M = {}

local client = require("nsug.client")
local ghost = require("nsug.ghost")
local recent = require("nsug.recent")
local utils = require("nsug.utils")
local config = require("nsug.config")

local timer_id = nil
local last_trigger_params = nil
local pending_request_id = 0
local cache = {}

local function count_cache_entries()
  local count = 0
  for _ in pairs(cache) do
    count = count + 1
  end

  return count
end

function M._cancel_timer()
  if timer_id then
    utils.debug("trigger cancel timer id=" .. tostring(timer_id))
    vim.fn.timer_stop(timer_id)
    timer_id = nil
  end
end

function M.setup(trigger_opts)
  M.debounce_ms = trigger_opts.debounce_ms or 150
  utils.log_state("trigger setup", {
    debounce_ms = M.debounce_ms,
    enabled = trigger_opts.enabled,
    max_lines = trigger_opts.max_lines,
    filetypes = trigger_opts.filetypes,
  })

  local augroup = vim.api.nvim_create_augroup("NsugTrigger", { clear = true })

  vim.api.nvim_create_autocmd("TextChangedI", {
    group = augroup,
    pattern = "*",
    callback = M.on_change,
  })

  vim.api.nvim_create_autocmd("InsertLeave", {
    group = augroup,
    pattern = "*",
    callback = function()
      M._cancel_timer()
      ghost.clear()
      last_trigger_params = nil
      utils.debug("trigger reset on InsertLeave")
    end,
  })

  vim.api.nvim_create_autocmd("CursorMovedI", {
    group = augroup,
    pattern = "*",
    callback = function()
      M._cancel_timer()
      if ghost.current_text then
        local cur = vim.api.nvim_win_get_cursor(0)
        local cur_row = cur[1] - 1
        local cur_col = cur[2]
        if cur_row ~= ghost.cursor_row or cur_col < ghost.cursor_col then
          utils.debug("trigger clearing ghost after cursor move: row=" .. cur_row .. ", col=" .. cur_col)
          ghost.clear()
        end
      end
    end,
  })

  vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost" }, {
    group = augroup,
    pattern = "*",
    callback = function(args)
      local filepath = vim.api.nvim_buf_get_name(args.buf)
      if filepath == "" or vim.bo[args.buf].buftype ~= "" then
        return
      end

      local workspace_root = utils.get_workspace_root(filepath)
      client.index_file(filepath, workspace_root)
    end,
  })
end

function M._get_cache_key(prefix, suffix, filepath)
  return string.format("%s||%s||%s", prefix, suffix, filepath)
end

function M._cleanup_cache()
  if not config.options.cache.enabled then
    cache = {}
    utils.debug("trigger cache disabled -> cleared all entries")
    return
  end
  
  local now = os.time() * 1000
  local ttl_ms = config.options.cache.ttl_ms or 30000
  
  for key, entry in pairs(cache) do
    if now - entry.timestamp > ttl_ms then
      cache[key] = nil
      utils.debug("trigger cache evicted key=" .. utils.preview_text(key, 120))
    end
  end
end

function M.on_change()
  utils.debug("trigger on_change fired")
  if not utils.should_trigger() then
    return
  end
  
  M._cancel_timer()
  ghost.clear()

  timer_id = vim.fn.timer_start(M.debounce_ms, function()
    timer_id = nil

    local buf = vim.api.nvim_get_current_buf()
    recent.track_buffer(buf, "edit")
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local cursor = vim.api.nvim_win_get_cursor(0)
    local row, col = cursor[1], cursor[2]

    local prefix = table.concat(vim.list_slice(lines, 1, row - 1), "\n")
    if row <= #lines then
      local current_line_prefix = lines[row]:sub(1, col)
      if row > 1 and prefix ~= "" then
        prefix = prefix .. "\n" .. current_line_prefix
      else
        prefix = current_line_prefix
      end
    end

    local suffix = ""
    if row <= #lines then
      suffix = lines[row]:sub(col + 1)
      if row < #lines then
        suffix = suffix .. "\n" .. table.concat(vim.list_slice(lines, row + 1), "\n")
      end
    end

    local filepath = vim.fn.expand("%:p")
    local workspace_root = utils.get_workspace_root(filepath)
    local params = { 
      filepath = filepath, 
      cursor_line = row, 
      cursor_col = col,
      prefix = prefix,
      suffix = suffix,
      workspace_root = workspace_root,
      additional_files = utils.get_open_workspace_files(workspace_root, buf),
      recent_files = recent.get_recent_files(filepath, workspace_root),
    }

    client.index_file(filepath, workspace_root)
    last_trigger_params = params
    
    pending_request_id = pending_request_id + 1
    local current_request_id = pending_request_id
    
    M._cleanup_cache()
    local cache_key = M._get_cache_key(prefix, suffix, filepath)
    local cached = cache[cache_key]
    
    if cached and config.options.cache.enabled then
      vim.schedule(function()
        if current_request_id == pending_request_id and 
           ghost.current_text == nil and
           cached.response and cached.response.completion and cached.response.completion ~= "" then
          ghost.show(cached.response)
        end
      end)
      return
    end

    client.request_completion(params, function(response)
      vim.schedule(function()
        if current_request_id == pending_request_id then
          utils.debug("trigger: received response")
          if response then
            utils.log_state("trigger response", {
              has_completion = response.completion ~= nil,
              completion_length = response.completion and #response.completion or 0,
              completion_preview = utils.preview_text(response.completion or "", 100),
            })
            if response.completion and response.completion ~= "" then
              ghost.show(response)
              if config.options.cache.enabled and response.is_complete ~= false then
                cache[cache_key] = { response = response, timestamp = os.time() * 1000 }
              end
            else
              utils.debug("trigger: empty completion in response")
            end
          else
            utils.debug("trigger: nil response")
          end
        else
          utils.debug("trigger: request ID mismatch, ignoring response")
        end
      end)
    end)
  end)
end

function M.cancel_pending()
  M._cancel_timer()
  pending_request_id = pending_request_id + 1
  last_trigger_params = nil
  ghost.clear()
  client.cancel_pending_request()
end

function M.clear_cache()
  cache = {}
end

function M.status()
  return {
    debounce_ms = M.debounce_ms,
    timer_active = timer_id ~= nil,
    pending_request_id = pending_request_id,
    has_last_trigger = last_trigger_params ~= nil,
    cache_entries = count_cache_entries(),
  }
end

return M
