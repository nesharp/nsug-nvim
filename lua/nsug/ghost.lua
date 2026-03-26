local M = {}

local ns = vim.api.nvim_create_namespace("nsug")
local utils = require("nsug.utils")

M.current_text = nil
M.current_response = nil
M.extmark_id = nil
M.cursor_row = nil
M.cursor_col = nil

function M.setup(ui_opts)
  M.highlight = ui_opts.highlight_group or "Comment"
  M.accept_key = ui_opts.accept_key or "<Tab>"
  M.accept_word_key = ui_opts.accept_word_key or "<C-]>"
  M.dismiss_key = ui_opts.dismiss_key or "<Esc>"
  utils.log_state("ghost setup", {
    highlight = M.highlight,
    accept_key = M.accept_key,
    accept_word_key = M.accept_word_key,
    dismiss_key = M.dismiss_key,
  })
end

local function split_text(text)
  return vim.split(text or "", "\n", { plain = true, trimempty = false })
end

local function default_range(row, col)
  return {
    start_line = row,
    end_line = row,
    start_column = col,
    end_column = col,
  }
end

local function build_virt_lines(lines, hl)
  local virt_lines = {}
  for i = 2, #lines do
    table.insert(virt_lines, { { lines[i], hl } })
  end
  return virt_lines
end

local function apply_text_edit(buf, range, text)
  local replacement = split_text(text)

  vim.api.nvim_buf_set_text(
    buf,
    range.start_line,
    range.start_column,
    range.end_line,
    range.end_column,
    replacement
  )

  local new_row = range.start_line + #replacement - 1
  local last_line = replacement[#replacement] or ""
  local new_col

  if #replacement == 1 then
    new_col = range.start_column + #last_line
  else
    new_col = #last_line
  end

  vim.api.nvim_win_set_cursor(0, { new_row + 1, new_col })
end

function M.show(response)
  M.clear()

  if type(response) ~= "table" then
    response = { completion = response }
  end

  local text = response.completion
  if not text or text == "" then
    utils.debug("ghost.show: empty text, returning")
    return
  end

  M.current_text = text
  M.current_response = response

  local cursor = vim.api.nvim_win_get_cursor(0)
  M.cursor_row = cursor[1] - 1
  M.cursor_col = cursor[2]

  local buf = vim.api.nvim_get_current_buf()
  local lines = split_text(text)

  utils.log_state("ghost show", {
    line_count = #lines,
    cursor_row = M.cursor_row,
    cursor_col = M.cursor_col,
    preview = utils.preview_text(text, 160),
    has_apply_text = response.apply_text ~= nil,
    range_replace = response.range_replace,
    is_complete = response.is_complete,
  })

  local extmark_opts = {
    virt_text = { { lines[1], M.highlight } },
    virt_text_pos = "inline",
    hl_mode = "combine",
    priority = 100,
    strict = false,
  }

  if #lines > 1 then
    extmark_opts.virt_lines = build_virt_lines(lines, M.highlight)
    extmark_opts.virt_lines_above = false
  end

  local ok, result = pcall(vim.api.nvim_buf_set_extmark, buf, ns, M.cursor_row, M.cursor_col, extmark_opts)
  if not ok then
    utils.error("failed to set extmark: " .. tostring(result))
    M.current_text = nil
    M.current_response = nil
    return
  end

  M.extmark_id = result
  M._bind_keys(buf)
end

function M.clear()
  local had_text = M.current_text ~= nil

  M.current_text = nil
  M.current_response = nil
  M.extmark_id = nil
  M.cursor_row = nil
  M.cursor_col = nil

  local buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)

  if had_text then
    M._unbind_keys(buf)
  end
end

function M.accept()
  if not M.current_text or M.current_text == "" then
    utils.debug("ghost accept skipped: no current text")
    return
  end

  local response = M.current_response or {}
  local buf = vim.api.nvim_get_current_buf()
  local row = M.cursor_row
  local col = M.cursor_col
  local apply_text = response.apply_text or M.current_text
  local range_replace = response.range_replace or default_range(row, col)

  M.clear()

  utils.log_state("ghost accept", {
    range_replace = range_replace,
    preview = utils.preview_text(apply_text, 160),
  })

  apply_text_edit(buf, range_replace, apply_text)
end

function M.accept_word()
  if not M.current_text or M.current_text == "" then
    utils.debug("ghost accept_word skipped: no current text")
    return
  end

  local response = M.current_response or {}
  local range = response.range_replace or default_range(M.cursor_row, M.cursor_col)
  local is_simple_insert = range.start_line == M.cursor_row
    and range.end_line == M.cursor_row
    and range.start_column == M.cursor_col
    and range.end_column == M.cursor_col

  if not is_simple_insert or (response.apply_text and response.apply_text ~= M.current_text) then
    M.accept()
    return
  end

  local text = M.current_text
  local first_word = text:match("^%S+")
  if not first_word then
    first_word = text:match("^%s+%S*") or text
  end

  if not first_word or first_word == "" then
    M.clear()
    return
  end

  local remaining = text:sub(#first_word + 1)
  local buf = vim.api.nvim_get_current_buf()
  local row = M.cursor_row
  local col = M.cursor_col

  apply_text_edit(buf, default_range(row, col), first_word)

  if remaining == "" then
    M.clear()
    return
  end

  M.current_text = nil
  M.current_response = nil
  M.extmark_id = nil
  M.cursor_row = row
  M.cursor_col = col + #first_word

  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)

  local rem_lines = split_text(remaining)
  local extmark_opts = {
    virt_text = { { rem_lines[1], M.highlight } },
    virt_text_pos = "inline",
    hl_mode = "combine",
    priority = 100,
  }

  if #rem_lines > 1 then
    extmark_opts.virt_lines = build_virt_lines(rem_lines, M.highlight)
    extmark_opts.virt_lines_above = false
  end

  M.extmark_id = vim.api.nvim_buf_set_extmark(buf, ns, row, M.cursor_col, extmark_opts)
  M.current_text = remaining
  M.current_response = {
    completion = remaining,
    apply_text = remaining,
    range_replace = default_range(row, M.cursor_col),
    is_complete = true,
  }
end

function M._bind_keys(buf)
  local opts = { buffer = buf, nowait = true }

  vim.keymap.set("i", M.accept_key, function()
    M.accept()
  end, vim.tbl_extend("force", opts, { desc = "nsug: accept completion" }))

  vim.keymap.set("i", M.accept_word_key, function()
    M.accept_word()
  end, vim.tbl_extend("force", opts, { desc = "nsug: accept next word" }))

  vim.keymap.set("i", M.dismiss_key, function()
    M.clear()
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
  end, vim.tbl_extend("force", opts, { desc = "nsug: dismiss" }))
end

function M._unbind_keys(buf)
  pcall(vim.keymap.del, "i", M.accept_key, { buffer = buf })
  pcall(vim.keymap.del, "i", M.accept_word_key, { buffer = buf })
  pcall(vim.keymap.del, "i", M.dismiss_key, { buffer = buf })
end

return M
