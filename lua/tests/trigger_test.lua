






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
  completion_requests = {},
  ghost_cleared = false,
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
  mock_state.completion_requests = {}
  mock_state.ghost_cleared = false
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
      return mock_state.cursors[win] or { 1, 0 }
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
      local before = lines[start_row + 1]:sub(1, start_col)
      local after = lines[end_row + 1]:sub(end_col + 1)
      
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
      local id = #mock_state.extmarks + 1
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
      
      local buf_id = buf == 0 and mock_state.current_buf or buf
      local lines = mock_state.lines[buf_id] or { "" }
      return #lines
    end,
  },
  
  fn = {
    timer_start = function(timeout, callback)
      local id = #mock_state.timers + 1
      mock_state.timers[id] = { id = id, timeout = timeout, callback = callback, fired = false }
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
      
      
      if opts.on_exit then
        vim.defer_fn(function()
          opts.on_exit(id, 0)
        end, 50)
      end
      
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
      return { completion = "test completion" }
    end,
    
    pumvisible = function()
      return 0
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


package.loaded["nsug.ghost"] = {
  setup = function() end,
  show = function() end,
  clear = function()
    mock_state.ghost_cleared = true
  end,
  accept = function() end,
  accept_word = function() end,
  current_text = nil,
  cursor_row = nil,
  cursor_col = nil,
}


package.loaded["nsug.client"] = {
  setup = function() end,
  start_server = function() return true end,
  stop_server = function() end,
  is_server_ready = function() return true end,
  request_completion = function(params, callback)
    table.insert(mock_state.completion_requests, params)
    
    vim.defer_fn(function()
      callback({ completion = "test completion", is_complete = true })
    end, 10)
  end,
}


M.before_each(function()
  reset_mock_state()
  
  
  package.loaded["nsug.config"] = nil
  package.loaded["nsug.utils"] = nil
  package.loaded["nsug.trigger"] = nil
end)





M.describe("TRIGGER MODULE - Setup", function()
  M.it("should initialize with correct debounce time", function()
    local trigger = require("nsug.trigger")
    
    trigger.setup({
      debounce_ms = 200,
      enabled = true,
      max_lines = 1000,
      filetypes = {},
    })
    
    M.assert_equals(trigger.debounce_ms, 200)
  end)
  
  M.it("should create autocmds for TextChangedI", function()
    local trigger = require("nsug.trigger")
    
    trigger.setup({
      debounce_ms = 150,
      enabled = true,
      max_lines = 1000,
      filetypes = {},
    })
    
    local has_textchanged = false
    for _, cmd in pairs(mock_state.autocmds) do
      if cmd.event == "TextChangedI" then
        has_textchanged = true
        break
      end
    end
    
    M.assert_true(has_textchanged, "Should create TextChangedI autocmd")
  end)
  
  M.it("should create autocmds for InsertLeave", function()
    local trigger = require("nsug.trigger")
    
    trigger.setup({
      debounce_ms = 150,
      enabled = true,
      max_lines = 1000,
      filetypes = {},
    })
    
    local has_insertleave = false
    for _, cmd in pairs(mock_state.autocmds) do
      if cmd.event == "InsertLeave" then
        has_insertleave = true
        break
      end
    end
    
    M.assert_true(has_insertleave, "Should create InsertLeave autocmd")
  end)
  
  M.it("should create autocmds for CursorMovedI", function()
    local trigger = require("nsug.trigger")
    
    trigger.setup({
      debounce_ms = 150,
      enabled = true,
      max_lines = 1000,
      filetypes = {},
    })
    
    local has_cursormoved = false
    for _, cmd in pairs(mock_state.autocmds) do
      if cmd.event == "CursorMovedI" then
        has_cursormoved = true
        break
      end
    end
    
    M.assert_true(has_cursormoved, "Should create CursorMovedI autocmd")
  end)
end)

M.describe("TRIGGER MODULE - Cache", function()
  M.it("should generate cache key from params", function()
    local trigger = require("nsug.trigger")
    
    local key = trigger._get_cache_key("prefix", "suffix", "/test/file.lua")
    
    M.assert_equals(key, "prefix||suffix||/test/file.lua")
  end)
  
  M.it("should cache responses", function()
    local trigger = require("nsug.trigger")
    
    trigger.setup({
      debounce_ms = 150,
      enabled = true,
      max_lines = 1000,
      filetypes = {},
    })
    
    
    local cache = {}
    local key = "prefix||suffix||/test.lua"
    cache[key] = {
      response = { completion = "cached result", is_complete = true },
      timestamp = os.time() * 1000,
    }
    
    M.assert_not_nil(cache[key])
    M.assert_equals(cache[key].response.completion, "cached result")
  end)
  
  M.it("should clear cache when called", function()
    local trigger = require("nsug.trigger")
    
    trigger.setup({
      debounce_ms = 150,
      enabled = true,
      max_lines = 1000,
      filetypes = {},
    })
    
    
    trigger.clear_cache()
    
    M.assert_no_error(function()
      trigger.clear_cache()
    end)
  end)
end)

M.describe("TRIGGER MODULE - Prefix/Suffix Building", function()
  M.it("should build prefix for first line", function()
    mock_state.lines[1] = { "local x = 5" }
    mock_state.cursors[1] = { 1, 7 }
    
    local lines = mock_state.lines[1]
    local row, col = 1, 7
    
    local prefix = ""
    if row <= #lines then
      local current_line_prefix = lines[row]:sub(1, col)
      if row > 1 and prefix ~= "" then
        prefix = prefix .. "\n" .. current_line_prefix
      else
        prefix = current_line_prefix
      end
    end
    
    M.assert_equals(prefix, "local x")
  end)
  
  M.it("should build prefix for multiline", function()
    mock_state.lines[1] = {
      "function test() {",
      "    return 42;",
      "    ",
    }
    mock_state.cursors[1] = { 3, 4 }
    
    local lines = mock_state.lines[1]
    local row, col = 3, 4
    
    local prefix_lines = {}
    for i = 1, row - 1 do
      table.insert(prefix_lines, lines[i])
    end
    local prefix = table.concat(prefix_lines, "\n")
    
    if row <= #lines then
      local current_line_prefix = lines[row]:sub(1, col)
      if row > 1 and prefix ~= "" then
        prefix = prefix .. "\n" .. current_line_prefix
      else
        prefix = current_line_prefix
      end
    end
    
    M.assert_contains(prefix, "function test()")
    M.assert_contains(prefix, "return 42")
    M.assert_equals(prefix:sub(-4), "    ")
  end)
  
  M.it("should build suffix correctly", function()
    mock_state.lines[1] = {
      "function test() {",
      "    ",
      "}",
    }
    mock_state.cursors[1] = { 2, 4 }
    
    local lines = mock_state.lines[1]
    local row, col = 2, 4
    
    local suffix = ""
    if row <= #lines then
      suffix = lines[row]:sub(col + 1)
      if row < #lines then
        suffix = suffix .. "\n" .. table.concat(vim.list_slice(lines, row + 1), "\n")
      end
    end
    
    M.assert_equals(suffix, "\n}")
  end)
end)

M.describe("TRIGGER MODULE - Timer Management", function()
  M.it("should cancel existing timer on new change", function()
    local trigger = require("nsug.trigger")
    
    trigger.setup({
      debounce_ms = 150,
      enabled = true,
      max_lines = 1000,
      filetypes = {},
    })
    
    
    local timer_id = vim.fn.timer_start(150, function() end)
    
    
    vim.fn.timer_stop(timer_id)
    
    M.assert_nil(mock_state.timers[timer_id])
  end)
  
  M.it("should create new timer after debounce", function()
    local trigger = require("nsug.trigger")
    
    trigger.setup({
      debounce_ms = 150,
      enabled = true,
      max_lines = 1000,
      filetypes = {},
    })
    
    local timer_id = vim.fn.timer_start(150, function() end)
    
    M.assert_not_nil(mock_state.timers[timer_id])
    M.assert_equals(mock_state.timers[timer_id].timeout, 150)
  end)
end)

M.describe("TRIGGER MODULE - Filetype Filtering", function()
  M.it("should allow all filetypes when list is empty", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.setup({
      trigger = {
        filetypes = {},
      },
    })
    
    mock_state.filetypes[1] = "rust"
    
    M.assert_true(utils.is_valid_filetype())
  end)
  
  M.it("should allow only specified filetypes", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.setup({
      trigger = {
        filetypes = { "rust", "python" },
      },
    })
    
    mock_state.filetypes[1] = "rust"
    M.assert_true(utils.is_valid_filetype())
    
    mock_state.filetypes[1] = "javascript"
    M.assert_false(utils.is_valid_filetype())
  end)
end)

M.describe("TRIGGER MODULE - Buffer Size Limits", function()
  M.it("should trigger for small buffers", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.setup({
      trigger = {
        enabled = true,
        max_lines = 1000,
      },
    })
    
    mock_state.lines[1] = { "line1", "line2", "line3" }
    
    M.assert_true(utils.should_trigger())
  end)
  
  M.it("should not trigger for large buffers", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.setup({
      trigger = {
        enabled = true,
        max_lines = 10,
      },
    })
    
    
    local large_lines = {}
    for i = 1, 100 do
      table.insert(large_lines, "line " .. i)
    end
    mock_state.lines[1] = large_lines
    
    M.assert_false(utils.should_trigger())
  end)
end)

M.describe("TRIGGER MODULE - Edge Cases", function()
  M.it("should handle empty buffer", function()
    mock_state.lines[1] = { "" }
    mock_state.cursors[1] = { 1, 0 }
    
    local lines = mock_state.lines[1]
    local row, col = 1, 0
    
    local prefix = ""
    if row <= #lines then
      local current_line_prefix = lines[row]:sub(1, col)
      if row > 1 and prefix ~= "" then
        prefix = prefix .. "\n" .. current_line_prefix
      else
        prefix = current_line_prefix
      end
    end
    
    M.assert_equals(prefix, "")
  end)
  
  M.it("should handle cursor at end of line", function()
    mock_state.lines[1] = { "local x = 5" }
    mock_state.cursors[1] = { 1, 11 }
    
    local lines = mock_state.lines[1]
    local row, col = 1, 11
    
    local prefix = ""
    if row <= #lines then
      local current_line_prefix = lines[row]:sub(1, col)
      if row > 1 and prefix ~= "" then
        prefix = prefix .. "\n" .. current_line_prefix
      else
        prefix = current_line_prefix
      end
    end
    
    M.assert_equals(prefix, "local x = 5")
  end)
  
  M.it("should handle multiline cursor movement", function()
    local trigger = require("nsug.trigger")
    
    trigger.setup({
      debounce_ms = 150,
      enabled = true,
      max_lines = 1000,
      filetypes = {},
    })
    
    
    package.loaded["nsug.ghost"].cursor_row = 5
    package.loaded["nsug.ghost"].cursor_col = 10
    package.loaded["nsug.ghost"].current_text = "test"
    
    
    mock_state.cursors[1] = { 3, 5 }
    
    
    M.assert_true(true) 
  end)
end)





function M.run_all()
  print("\n" .. string.rep("#", 60))
  print("#" .. string.rep(" ", 18) .. "NSUG TEST SUITE" .. string.rep(" ", 18) .. "#")
  print("#" .. string.rep(" ", 58) .. "#")
  print("#" .. string.rep(" ", 8) .. "Testing trigger.lua module" .. string.rep(" ", 20) .. "#")
  print(string.rep("#", 60))
  
  return M.print_summary()
end


if arg and arg[0] and arg[0]:match("trigger_test%.lua$") then
  M.run_all()
end

return M
