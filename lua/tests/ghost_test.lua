






local M = {}





local tests = {}
local passed = 0
local failed = 0
local current_suite = nil
local before_each_fn = nil
local after_each_fn = nil

function M.describe(name, fn)
  current_suite = name
  print("\n" .. string.rep("=", 60))
  print("TEST SUITE: " .. name)
  print(string.rep("=", 60))
  fn()
  current_suite = nil
end

function M.before_each(fn)
  before_each_fn = fn
end

function M.after_each(fn)
  after_each_fn = fn
end

function M.it(name, fn)
  if before_each_fn then
    before_each_fn()
  end
  
  local ok, err = pcall(fn)
  if ok then
    passed = passed + 1
    print("  ✓ " .. name)
  else
    failed = failed + 1
    print("  ✗ " .. name)
    print("    Error: " .. tostring(err))
  end
  
  if after_each_fn then
    after_each_fn()
  end
end

function M.assert_equals(actual, expected, msg)
  if actual ~= expected then
    error(string.format("%s\n  Expected: %s\n  Actual: %s", 
      msg or "Assertion failed", 
      vim.inspect(expected), 
      vim.inspect(actual)))
  end
end

function M.assert_not_equals(actual, unexpected, msg)
  if actual == unexpected then
    error(string.format("%s\n  Expected NOT: %s\n  Actual: %s",
      msg or "Assertion failed",
      vim.inspect(unexpected),
      vim.inspect(actual)))
  end
end

function M.assert_true(value, msg)
  if not value then
    error(msg or "Expected true, got false")
  end
end

function M.assert_false(value, msg)
  if value then
    error(msg or "Expected false, got true")
  end
end

function M.assert_nil(value, msg)
  if value ~= nil then
    error(string.format("%s\n  Expected nil, got: %s",
      msg or "Assertion failed",
      vim.inspect(value)))
  end
end

function M.assert_not_nil(value, msg)
  if value == nil then
    error(msg or "Expected non-nil value")
  end
end

function M.assert_type(value, expected_type, msg)
  if type(value) ~= expected_type then
    error(string.format("%s\n  Expected type: %s\n  Actual type: %s\n  Value: %s",
      msg or "Type assertion failed",
      expected_type,
      type(value),
      vim.inspect(value)))
  end
end

function M.assert_contains(str, substr, msg)
  if not str or not str:find(substr, 1, true) then
    error(string.format("%s\n  String: %s\n  Should contain: %s",
      msg or "Assertion failed",
      vim.inspect(str),
      vim.inspect(substr)))
  end
end

function M.assert_not_contains(str, substr, msg)
  if str and str:find(substr, 1, true) then
    error(string.format("%s\n  String: %s\n  Should NOT contain: %s",
      msg or "Assertion failed",
      vim.inspect(str),
      vim.inspect(substr)))
  end
end

function M.assert_table_has_key(tbl, key, msg)
  if tbl[key] == nil then
    error(string.format("%s\n  Table: %s\n  Should have key: %s",
      msg or "Key assertion failed",
      vim.inspect(tbl),
      vim.inspect(key)))
  end
end

function M.assert_no_error(fn, msg)
  local ok, err = pcall(fn)
  if not ok then
    error(string.format("%s\n  Error: %s",
      msg or "Expected no error",
      tostring(err)))
  end
end

function M.print_summary()
  print("\n" .. string.rep("=", 60))
  print(string.format("RESULTS: %d passed, %d failed", passed, failed))
  print(string.rep("=", 60))
  return failed == 0
end





local mock_state = {
  buffers = {},
  windows = {},
  cursors = {},
  extmarks = {},
  namespaces = {},
  keymaps = {},
  autocmds = {},
  augroups = {},
  timers = {},
  jobs = {},
  notifications = {},
  filetypes = {},
  lines = {},
  options = {},
  current_buf = 1,
  current_win = 1,
  last_extmark_id = 0,
}

local function reset_mock_state()
  mock_state.buffers = { { id = 1, lines = { "" } } }
  mock_state.windows = { { id = 1, buf = 1, cursor = { 1, 0 } } }
  mock_state.cursors = { [1] = { 1, 0 } }
  mock_state.extmarks = {}
  mock_state.namespaces = {}
  mock_state.keymaps = {}
  mock_state.autocmds = {}
  mock_state.augroups = {}
  mock_state.timers = {}
  mock_state.jobs = {}
  mock_state.notifications = {}
  mock_state.filetypes = { [1] = "lua" }
  mock_state.lines = { [1] = { "local x = 5" } }
  mock_state.options = {}
  mock_state.current_buf = 1
  mock_state.current_win = 1
  mock_state.last_extmark_id = 0
end

local mock_vim = {
  api = {
    nvim_create_namespace = function(name)
      local id = #mock_state.namespaces + 1
      mock_state.namespaces[id] = { name = name, id = id }
      return id
    end,
    
    nvim_get_current_buf = function()
      return mock_state.current_buf
    end,
    
    nvim_set_current_buf = function(buf)
      mock_state.current_buf = buf
    end,
    
    nvim_get_current_win = function()
      return mock_state.current_win
    end,
    
    nvim_win_get_cursor = function(win)
      
      local win_id = win == 0 and mock_state.current_win or win
      return mock_state.cursors[win_id] or { 1, 0 }
    end,
    
    nvim_win_set_cursor = function(win, cursor)
      mock_state.cursors[win] = cursor
    end,
    
    nvim_buf_get_lines = function(buf, start_line, end_line, strict)
      local lines = mock_state.lines[buf] or { "" }
      if end_line == -1 then
        end_line = #lines
      end
      local result = {}
      for i = start_line + 1, end_line do
        if lines[i] then
          table.insert(result, lines[i])
        end
      end
      return result
    end,
    
    nvim_buf_set_lines = function(buf, start_line, end_line, strict, lines)
      local current = mock_state.lines[buf] or {}
      local new_lines = {}
      
      for i = 1, start_line do
        new_lines[i] = current[i] or ""
      end
      
      for i, line in ipairs(lines) do
        new_lines[start_line + i] = line
      end
      
      if end_line == -1 then
        end_line = #current
      end
      
      for i = end_line + 1, #current do
        new_lines[#new_lines + 1] = current[i]
      end
      
      mock_state.lines[buf] = new_lines
    end,
    
    nvim_buf_set_text = function(buf, start_row, start_col, end_row, end_col, text)
      local lines = mock_state.lines[buf] or { "" }
      
      while #lines < start_row + 1 do
        table.insert(lines, "")
      end
      while #lines < end_row + 1 do
        table.insert(lines, "")
      end
      
      local before = lines[start_row + 1]:sub(1, start_col)
      local after = lines[end_row + 1] and lines[end_row + 1]:sub(end_col + 1) or ""
      
      if #text == 1 then
        lines[start_row + 1] = before .. text[1] .. after
      else
        lines[start_row + 1] = before .. text[1]
        for i = 2, #text - 1 do
          table.insert(lines, start_row + i, text[i])
        end
        lines[start_row + #text] = text[#text] .. after
      end
      
      mock_state.lines[buf] = lines
    end,
    
    nvim_buf_set_extmark = function(buf, ns_id, row, col, opts)
      mock_state.last_extmark_id = mock_state.last_extmark_id + 1
      local id = mock_state.last_extmark_id
      mock_state.extmarks[id] = {
        id = id,
        buf = buf,
        ns_id = ns_id,
        row = row,
        col = col,
        opts = opts,
      }
      return id
    end,
    
    nvim_buf_del_extmark = function(buf, ns_id, id)
      mock_state.extmarks[id] = nil
    end,
    
    nvim_buf_clear_namespace = function(buf, ns_id, start, stop)
      for id, mark in pairs(mock_state.extmarks) do
        if mark.buf == buf and mark.ns_id == ns_id then
          mock_state.extmarks[id] = nil
        end
      end
    end,
    
    nvim_create_augroup = function(name, opts)
      local id = #mock_state.augroups + 1
      mock_state.augroups[id] = { name = name, opts = opts }
      return id
    end,
    
    nvim_create_autocmd = function(event, opts)
      local id = #mock_state.autocmds + 1
      mock_state.autocmds[id] = { event = event, opts = opts }
      return id
    end,
    
    nvim_del_autocmd = function(id)
      mock_state.autocmds[id] = nil
    end,
    
    nvim_feedkeys = function(keys, mode, escape)
      
    end,
    
    nvim_replace_termcodes = function(str, from_part, do_lt, special)
      return str:gsub("<(.-)>", function(code)
        local codes = {
          Tab = "\t",
          Esc = "\27",
          CR = "\r",
          LF = "\n",
          Space = " ",
        }
        return codes[code] or str
      end)
    end,
    
    nvim_buf_line_count = function(buf)
      local lines = mock_state.lines[buf] or { "" }
      return #lines
    end,
  },
  
  fn = {
    timer_start = function(timeout, callback)
      local id = #mock_state.timers + 1
      mock_state.timers[id] = { id = id, timeout = timeout, callback = callback }
      return id
    end,
    
    timer_stop = function(id)
      mock_state.timers[id] = nil
    end,
    
    expand = function(expr)
      if expr == "%:p" then
        return "/test/file.lua"
      end
      return expr
    end,
    
    stdpath = function(what)
      return "/home/user/.local/share/nvim"
    end,
    
    executable = function(cmd)
      return 1
    end,
    
    jobstart = function(cmd, opts)
      local id = #mock_state.jobs + 1
      mock_state.jobs[id] = { id = id, cmd = cmd, opts = opts }
      return id
    end,
    
    jobstop = function(id)
      mock_state.jobs[id] = nil
    end,
    
    getcwd = function()
      return "/test/workspace"
    end,
    
    json_encode = function(obj)
      return "{}"
    end,
    
    json_decode = function(str)
      return {}
    end,
  },
  
  keymap = {
    set = function(mode, lhs, rhs, opts)
      local key = mode .. "_" .. lhs
      mock_state.keymaps[key] = { mode = mode, lhs = lhs, rhs = rhs, opts = opts }
    end,
    
    del = function(mode, lhs, opts)
      local key = mode .. "_" .. lhs
      mock_state.keymaps[key] = nil
    end,
  },
  
  bo = setmetatable({}, {
    __index = function(_, key)
      if key == "filetype" then
        return mock_state.filetypes[mock_state.current_buf] or ""
      end
      return nil
    end,
    __newindex = function(_, key, value)
      if key == "filetype" then
        mock_state.filetypes[mock_state.current_buf] = value
      end
    end,
  }),
  
  split = function(str, sep, opts)
    local result = {}
    if sep == "\n" and opts and opts.plain then
      local start = 1
      while true do
        local idx = str:find(sep, start, true)
        if not idx then
          table.insert(result, str:sub(start))
          break
        end
        table.insert(result, str:sub(start, idx - 1))
        start = idx + #sep
      end
    else
      for line in str:gmatch("[^" .. sep .. "]+") do
        table.insert(result, line)
      end
    end
    return result
  end,
  
  list_slice = function(list, start_idx, end_idx)
    local result = {}
    end_idx = end_idx or #list
    for i = start_idx, end_idx do
      if list[i] then
        table.insert(result, list[i])
      end
    end
    return result
  end,
  
  tbl_extend = function(mode, ...)
    local result = {}
    for _, tbl in ipairs({ ... }) do
      if type(tbl) == "table" then
        for k, v in pairs(tbl) do
          result[k] = v
        end
      end
    end
    return result
  end,
  
  tbl_deep_extend = function(mode, ...)
    local result = {}
    for _, tbl in ipairs({ ... }) do
      if type(tbl) == "table" then
        for k, v in pairs(tbl) do
          if type(v) == "table" and type(result[k]) == "table" then
            result[k] = vim.tbl_deep_extend(mode, result[k], v)
          else
            result[k] = v
          end
        end
      end
    end
    return result
  end,
  
  schedule = function(fn)
    vim.defer_fn(fn, 0)
  end,
  
  defer_fn = function(fn, timeout)
    local id = vim.fn.timer_start(timeout or 0, fn)
    return id
  end,
  
  notify = function(msg, level, opts)
    table.insert(mock_state.notifications, { msg = msg, level = level, opts = opts })
  end,
  
  inspect = function(val)
    if type(val) == "table" then
      local parts = {}
      for k, v in pairs(val) do
        table.insert(parts, tostring(k) .. "=" .. tostring(v))
      end
      return "{" .. table.concat(parts, ", ") .. "}"
    end
    return tostring(val)
  end,
  
  log = {
    levels = { DEBUG = 0, INFO = 1, WARN = 2, ERROR = 3 }
  },
}


_G.vim = mock_vim





package.path = package.path .. ";./lua/?.lua;./lua/?/init.lua"


M.before_each(function()
  reset_mock_state()
  
  
  package.loaded["nsug.config"] = nil
  package.loaded["nsug.utils"] = nil
  package.loaded["nsug.ghost"] = nil
end)





M.describe("GHOST MODULE - Setup", function()
  M.it("should initialize with default UI options", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({
      highlight_group = "Comment",
      accept_key = "<Tab>",
      accept_word_key = "<C-]>",
      dismiss_key = "<Esc>",
    })
    
    M.assert_equals(ghost.highlight, "Comment")
    M.assert_equals(ghost.accept_key, "<Tab>")
    M.assert_equals(ghost.accept_word_key, "<C-]>")
    M.assert_equals(ghost.dismiss_key, "<Esc>")
  end)
  
  M.it("should use default values when options are nil", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({})
    
    M.assert_equals(ghost.highlight, "Comment")
    M.assert_equals(ghost.accept_key, "<Tab>")
    M.assert_equals(ghost.accept_word_key, "<C-]>")
    M.assert_equals(ghost.dismiss_key, "<Esc>")
  end)
  
  M.it("should allow custom keybindings", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({
      highlight_group = "Special",
      accept_key = "<CR>",
      accept_word_key = "<C-f>",
      dismiss_key = "<C-c>",
    })
    
    M.assert_equals(ghost.highlight, "Special")
    M.assert_equals(ghost.accept_key, "<CR>")
    M.assert_equals(ghost.accept_word_key, "<C-f>")
    M.assert_equals(ghost.dismiss_key, "<C-c>")
  end)
end)

M.describe("GHOST MODULE - Show", function()
  M.it("should display single line completion", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    ghost.show({ completion = "test completion" })
    
    M.assert_equals(ghost.current_text, "test completion")
    M.assert_not_nil(ghost.extmark_id)
    M.assert_not_nil(mock_state.extmarks[ghost.extmark_id])
  end)
  
  M.it("should display multiline completion", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    ghost.show({
      completion = "line1\nline2\nline3",
    })
    
    M.assert_equals(ghost.current_text, "line1\nline2\nline3")
    M.assert_not_nil(ghost.extmark_id)
    
    local extmark = mock_state.extmarks[ghost.extmark_id]
    M.assert_not_nil(extmark)
    M.assert_not_nil(extmark.opts.virt_lines)
    M.assert_equals(#extmark.opts.virt_lines, 2) 
  end)
  
  M.it("should handle empty completion", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    ghost.show({ completion = "" })
    
    M.assert_nil(ghost.current_text)
    M.assert_nil(ghost.extmark_id)
  end)
  
  M.it("should handle nil completion", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    ghost.show({ completion = nil })
    
    M.assert_nil(ghost.current_text)
  end)
  
  M.it("should handle string response directly", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    ghost.show("direct string")
    
    M.assert_equals(ghost.current_text, "direct string")
  end)
  
  M.it("should track cursor position", function()
    local ghost = require("nsug.ghost")
    
    mock_state.cursors[1] = { 3, 10 }
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({ completion = "test" })
    
    M.assert_equals(ghost.cursor_row, 2) 
    M.assert_equals(ghost.cursor_col, 10)
  end)
  
  M.it("should bind keys when showing", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({
      highlight_group = "Comment",
      accept_key = "<Tab>",
      accept_word_key = "<C-]>",
      dismiss_key = "<Esc>",
    })
    
    ghost.show({ completion = "test" })
    
    M.assert_not_nil(mock_state.keymaps["i_<Tab>"])
    M.assert_not_nil(mock_state.keymaps["i_<C-]>"])
    M.assert_not_nil(mock_state.keymaps["i_<Esc>"])
  end)
  
  M.it("should store full response", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    local response = {
      completion = "test",
      apply_text = "apply this",
      range_replace = { start_line = 0, end_line = 0, start_column = 0, end_column = 0 },
      is_complete = true,
    }
    
    ghost.show(response)
    
    M.assert_equals(ghost.current_response.completion, "test")
    M.assert_equals(ghost.current_response.apply_text, "apply this")
  end)
end)

M.describe("GHOST MODULE - Clear", function()
  M.it("should clear ghost text", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({ completion = "test" })
    
    M.assert_not_nil(ghost.current_text)
    
    ghost.clear()
    
    M.assert_nil(ghost.current_text)
    M.assert_nil(ghost.extmark_id)
    M.assert_nil(ghost.cursor_row)
    M.assert_nil(ghost.cursor_col)
  end)
  
  M.it("should clear extmarks", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({ completion = "test" })
    
    local extmark_count = 0
    for _ in pairs(mock_state.extmarks) do
      extmark_count = extmark_count + 1
    end
    M.assert_true(extmark_count > 0)
    
    ghost.clear()
    
    extmark_count = 0
    for _ in pairs(mock_state.extmarks) do
      extmark_count = extmark_count + 1
    end
    M.assert_equals(extmark_count, 0)
  end)
  
  M.it("should unbind keys when clearing", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({
      highlight_group = "Comment",
      accept_key = "<Tab>",
      accept_word_key = "<C-]>",
      dismiss_key = "<Esc>",
    })
    
    ghost.show({ completion = "test" })
    M.assert_not_nil(mock_state.keymaps["i_<Tab>"])
    
    ghost.clear()
    
    M.assert_nil(mock_state.keymaps["i_<Tab>"])
    M.assert_nil(mock_state.keymaps["i_<C-]>"])
    M.assert_nil(mock_state.keymaps["i_<Esc>"])
  end)
  
  M.it("should handle clear when nothing is shown", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    M.assert_no_error(function()
      ghost.clear()
    end)
  end)
end)

M.describe("GHOST MODULE - Accept", function()
  M.it("should accept full completion", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({ completion = "hello world" })
    
    ghost.accept()
    
    M.assert_nil(ghost.current_text)
    
    M.assert_contains(mock_state.lines[1][1], "hello world")
  end)
  
  M.it("should use apply_text when available", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({
      completion = "display text",
      apply_text = "actual text to apply",
      range_replace = { start_line = 0, end_line = 0, start_column = 0, end_column = 0 },
    })
    
    ghost.accept()
    
    M.assert_contains(mock_state.lines[1][1], "actual text to apply")
  end)
  
  M.it("should handle multiline accept", function()
    local ghost = require("nsug.ghost")
    
    
    mock_state.lines[1] = { "" }
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({
      completion = "line1\nline2\nline3",
      range_replace = { start_line = 0, end_line = 0, start_column = 0, end_column = 0 },
    })
    
    ghost.accept()
    
    M.assert_equals(#mock_state.lines[1], 3)
    M.assert_equals(mock_state.lines[1][1], "line1")
    M.assert_equals(mock_state.lines[1][2], "line2")
    M.assert_equals(mock_state.lines[1][3], "line3")
  end)
  
  M.it("should skip accept when no text", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    M.assert_no_error(function()
      ghost.accept()
    end)
  end)
  
  M.it("should update cursor position after accept", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({
      completion = "hello",
      range_replace = { start_line = 0, end_line = 0, start_column = 0, end_column = 0 },
    })
    
    ghost.accept()
    
    
    local cursor = mock_state.cursors[1]
    M.assert_not_nil(cursor)
  end)
end)

M.describe("GHOST MODULE - Accept Word", function()
  M.it("should accept first word only", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({
      completion = "hello world test",
      range_replace = { start_line = 0, end_line = 0, start_column = 0, end_column = 0 },
    })
    
    ghost.accept_word()
    
    M.assert_contains(mock_state.lines[1][1], "hello")
    M.assert_not_contains(mock_state.lines[1][1], "world")
  end)
  
  M.it("should show remaining text after accepting word", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({
      completion = "hello world",
      range_replace = { start_line = 0, end_line = 0, start_column = 0, end_column = 0 },
    })
    
    ghost.accept_word()
    
    M.assert_equals(ghost.current_text, " world")
    M.assert_not_nil(ghost.extmark_id)
  end)
  
  M.it("should clear when accepting last word", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({
      completion = "hello",
      range_replace = { start_line = 0, end_line = 0, start_column = 0, end_column = 0 },
    })
    
    ghost.accept_word()
    
    M.assert_nil(ghost.current_text)
  end)
  
  M.it("should fallback to accept for non-simple insert", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({
      completion = "hello",
      apply_text = "different text",
      range_replace = { start_line = 0, end_line = 1, start_column = 0, end_column = 5 },
    })
    
    ghost.accept_word()
    
    M.assert_nil(ghost.current_text)
    
    local buf_lines = mock_state.lines[1] or {}
    local line_text = buf_lines[1] or ""
    M.assert_contains(line_text, "different text")
  end)
  
  M.it("should handle completion with only whitespace", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    ghost.show({
      completion = "   ",
      range_replace = { start_line = 0, end_line = 0, start_column = 0, end_column = 0 },
    })
    
    ghost.accept_word()
    
    
    M.assert_nil(ghost.current_text)
  end)
end)

M.describe("GHOST MODULE - Keybindings", function()
  M.it("should bind accept key", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({
      highlight_group = "Comment",
      accept_key = "<Tab>",
    })
    
    ghost.show({ completion = "test" })
    
    local keymap = mock_state.keymaps["i_<Tab>"]
    M.assert_not_nil(keymap)
    M.assert_equals(keymap.mode, "i")
    M.assert_equals(keymap.lhs, "<Tab>")
    M.assert_not_nil(keymap.rhs)
  end)
  
  M.it("should bind accept_word key", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({
      highlight_group = "Comment",
      accept_word_key = "<C-]>",
    })
    
    ghost.show({ completion = "test" })
    
    local keymap = mock_state.keymaps["i_<C-]>"]
    M.assert_not_nil(keymap)
  end)
  
  M.it("should bind dismiss key", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({
      highlight_group = "Comment",
      dismiss_key = "<Esc>",
    })
    
    ghost.show({ completion = "test" })
    
    local keymap = mock_state.keymaps["i_<Esc>"]
    M.assert_not_nil(keymap)
  end)
  
  M.it("should unbind all keys on clear", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({
      highlight_group = "Comment",
      accept_key = "<Tab>",
      accept_word_key = "<C-]>",
      dismiss_key = "<Esc>",
    })
    
    ghost.show({ completion = "test" })
    ghost.clear()
    
    M.assert_nil(mock_state.keymaps["i_<Tab>"])
    M.assert_nil(mock_state.keymaps["i_<C-]>"])
    M.assert_nil(mock_state.keymaps["i_<Esc>"])
  end)
end)

M.describe("GHOST MODULE - Edge Cases", function()
  M.it("should handle show after clear", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    ghost.show({ completion = "first" })
    ghost.clear()
    ghost.show({ completion = "second" })
    
    M.assert_equals(ghost.current_text, "second")
  end)
  
  M.it("should handle rapid show/clear cycles", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    for i = 1, 10 do
      ghost.show({ completion = "test " .. i })
      ghost.clear()
    end
    
    M.assert_nil(ghost.current_text)
  end)
  
  M.it("should handle newlines in completion", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    ghost.show({
      completion = "function test() {\n    return 42;\n}",
    })
    
    M.assert_equals(ghost.current_text, "function test() {\n    return 42;\n}")
    M.assert_not_nil(ghost.extmark_id)
  end)
  
  M.it("should handle empty lines in multiline completion", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    ghost.show({
      completion = "line1\n\nline3",
    })
    
    M.assert_equals(ghost.current_text, "line1\n\nline3")
  end)
  
  M.it("should handle very long completion", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    local long_text = string.rep("a", 1000)
    ghost.show({ completion = long_text })
    
    M.assert_equals(ghost.current_text, long_text)
  end)
  
  M.it("should handle special characters in completion", function()
    local ghost = require("nsug.ghost")
    
    ghost.setup({ highlight_group = "Comment" })
    
    ghost.show({
      completion = "test\twith\ttabs\nand\nnewlines\r\nwindows",
    })
    
    M.assert_not_nil(ghost.current_text)
  end)
end)





function M.run_all()
  print("\n" .. string.rep("#", 60))
  print("#" .. string.rep(" ", 18) .. "NSUG TEST SUITE" .. string.rep(" ", 18) .. "#")
  print("#" .. string.rep(" ", 58) .. "#")
  print("#" .. string.rep(" ", 8) .. "Testing ghost.lua module" .. string.rep(" ", 22) .. "#")
  print(string.rep("#", 60))
  
  return M.print_summary()
end


if arg and arg[0] and arg[0]:match("ghost_test%.lua$") then
  M.run_all()
end

return M
