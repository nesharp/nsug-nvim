local M = {}

local utils = require("nsug.utils")

local MAX_TRACKED_FILES = 32
local MAX_RECENT_FILES = 5

local entries = {}

local function now_ms()
  return os.time() * 1000
end

local function is_trackable_buffer(bufnr)
  if not bufnr or bufnr == 0 then
    return false
  end

  local filepath = vim.api.nvim_buf_get_name(bufnr)
  if filepath == "" then
    return false
  end

  if vim.bo[bufnr].buftype ~= "" then
    return false
  end

  return true
end

local function prune_entries()
  local items = {}

  for path, entry in pairs(entries) do
    if vim.fn.filereadable(path) == 1 then
      table.insert(items, entry)
    else
      entries[path] = nil
    end
  end

  table.sort(items, function(a, b)
    return (a.last_touched_at or 0) > (b.last_touched_at or 0)
  end)

  for index = MAX_TRACKED_FILES + 1, #items do
    entries[items[index].path] = nil
  end
end

local function same_parent_bonus(current_path, candidate_path)
  local current_parent = vim.fn.fnamemodify(current_path, ":h")
  local candidate_parent = vim.fn.fnamemodify(candidate_path, ":h")
  if current_parent ~= "" and current_parent == candidate_parent then
    return 2500
  end

  return 0
end

function M.track_buffer(bufnr, reason)
  if not is_trackable_buffer(bufnr) then
    return
  end

  local filepath = vim.api.nvim_buf_get_name(bufnr)
  local timestamp = now_ms()
  local entry = entries[filepath] or {
    path = filepath,
    last_opened_at = 0,
    last_edited_at = 0,
    last_touched_at = 0,
    edit_count = 0,
  }

  if reason == "open" then
    entry.last_opened_at = timestamp
  elseif reason == "edit" then
    entry.last_edited_at = timestamp
    entry.edit_count = entry.edit_count + 1
  elseif reason == "write" then
    entry.last_edited_at = timestamp
  end

  entry.last_touched_at = timestamp
  entries[filepath] = entry
  prune_entries()
end

function M.get_recent_files(current_filepath, workspace_root, opts)
  opts = opts or {}
  local max_items = opts.max_items or MAX_RECENT_FILES
  local now = now_ms()
  local candidates = {}

  for path, entry in pairs(entries) do
    if path ~= current_filepath and vim.fn.filereadable(path) == 1 then
      if not workspace_root or workspace_root == "" or path:sub(1, #workspace_root) == workspace_root then
        local recency_anchor = math.max(entry.last_edited_at or 0, entry.last_opened_at or 0)
        local age_ms = math.max(0, now - recency_anchor)
        local score = (entry.edit_count or 0) * 10000 - age_ms + same_parent_bonus(current_filepath, path)

        table.insert(candidates, {
          path = path,
          last_opened_at = entry.last_opened_at,
          last_edited_at = entry.last_edited_at,
          edit_count = entry.edit_count,
          score = score,
        })
      end
    end
  end

  table.sort(candidates, function(a, b)
    if a.score == b.score then
      return (a.last_edited_at or 0) > (b.last_edited_at or 0)
    end
    return a.score > b.score
  end)

  local recent = {}
  for index = 1, math.min(max_items, #candidates) do
    table.insert(recent, {
      path = candidates[index].path,
      last_opened_at = candidates[index].last_opened_at,
      last_edited_at = candidates[index].last_edited_at,
      edit_count = candidates[index].edit_count,
    })
  end

  return recent
end

function M.setup()
  local augroup = vim.api.nvim_create_augroup("NsugRecentFiles", { clear = true })

  vim.api.nvim_create_autocmd("BufEnter", {
    group = augroup,
    pattern = "*",
    callback = function(args)
      M.track_buffer(args.buf, "open")
    end,
  })

  vim.api.nvim_create_autocmd({ "BufWritePost", "TextChanged", "TextChangedI" }, {
    group = augroup,
    pattern = "*",
    callback = function(args)
      M.track_buffer(args.buf, args.event == "BufWritePost" and "write" or "edit")
    end,
  })

  utils.debug("recent tracker setup complete")
end

return M
