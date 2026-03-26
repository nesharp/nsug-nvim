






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
    
    if debug and debug.traceback then
      print("    Stack: " .. debug.traceback():gsub("\n", "\n    "))
    end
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

function M.assert_matches(str, pattern, msg)
  if not str or not str:match(pattern) then
    error(string.format("%s\n  String: %s\n  Should match pattern: %s",
      msg or "Pattern assertion failed",
      vim.inspect(str),
      vim.inspect(pattern)))
  end
end

function M.assert_table_contains(tbl, value, msg)
  for _, v in ipairs(tbl) do
    if v == value then
      return
    end
  end
  error(string.format("%s\n  Table: %s\n  Should contain: %s",
    msg or "Table assertion failed",
    vim.inspect(tbl),
    vim.inspect(value)))
end

function M.assert_table_has_key(tbl, key, msg)
  if tbl[key] == nil then
    error(string.format("%s\n  Table: %s\n  Should have key: %s",
      msg or "Key assertion failed",
      vim.inspect(tbl),
      vim.inspect(key)))
  end
end

function M.assert_error(fn, msg)
  local ok, err = pcall(fn)
  if ok then
    error(msg or "Expected function to throw an error")
  end
  return err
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
  mock_state.lines = { [1] = { "" } }
  mock_state.options = {}
  mock_state.current_buf = 1
  mock_state.current_win = 1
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
      local lines = mock_state.lines[buf] or { "" }
      return #lines
    end,
    
    nvim_get_option_value = function(name, opts)
      return mock_state.options[name]
    end,
    
    nvim_set_option_value = function(name, value, opts)
      mock_state.options[name] = value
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
    
    timer_pause = function(id)
      if mock_state.timers[id] then
        mock_state.timers[id].paused = true
      end
    end,
    
    expand = function(expr)
      if expr == "%:p" then
        return "/test/file.lua"
      elseif expr == "%:e" then
        return "lua"
      end
      return expr
    end,
    
    stdpath = function(what)
      if what == "data" then
        return "/home/user/.local/share/nvim"
      elseif what == "config" then
        return "/home/user/.config/nvim"
      end
      return "/tmp"
    end,
    
    executable = function(cmd)
      local executables = {
        ["nsug-server"] = 1,
        ["curl"] = 1,
        ["/usr/bin/curl"] = 1,
        ["rust-analyzer"] = 1,
      }
      return executables[cmd] or 0
    end,
    
    jobstart = function(cmd, opts)
      local id = #mock_state.jobs + 1
      mock_state.jobs[id] = { id = id, cmd = cmd, opts = opts }
      
      
      if opts.on_stdout then
        vim.defer_fn(function()
          opts.on_stdout(id, { "Server listening on port 9123" })
        end, 100)
      end
      
      return id
    end,
    
    jobstop = function(id)
      local job = mock_state.jobs[id]
      if job and job.opts.on_exit then
        job.opts.on_exit(id, 0)
      end
      mock_state.jobs[id] = nil
    end,
    
    jobwait = function(ids, timeout)
      return {}
    end,
    
    filereadable = function(path)
      return 1
    end,
    
    isdirectory = function(path)
      return 1
    end,
    
    fnamemodify = function(path, mods)
      if mods == ":h" then
        return path:match("^(.*)/") or "."
      elseif mods == ":t" then
        return path:match("[^/]+$") or path
      end
      return path
    end,
    
    getcwd = function()
      return "/test/workspace"
    end,
    
    json_encode = function(obj)
      
      if type(obj) == "table" then
        local parts = {}
        for k, v in pairs(obj) do
          local key = type(k) == "string" and ('"' .. k .. '":') or ("" .. k .. ":")
          local val
          if type(v) == "string" then
            val = '"' .. v:gsub('"', '\\"') .. '"'
          elseif type(v) == "number" then
            val = tostring(v)
          elseif type(v) == "boolean" then
            val = tostring(v)
          elseif type(v) == "table" then
            val = vim.fn.json_encode(v)
          end
          table.insert(parts, key .. val)
        end
        return "{" .. table.concat(parts, ",") .. "}"
      end
      return tostring(obj)
    end,
    
    json_decode = function(str)
      
      if str:match('"status"%s*:%s*"ok"') then
        return { status = "ok" }
      end
      if str:match('"completion"') then
        return { completion = "test result" }
      end
      return {}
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


M.before_each(function()
  reset_mock_state()
end)





local config = require("nsug.config")

M.describe("CONFIG MODULE", function()
  M.it("should have correct default values", function()
    M.assert_equals(config.defaults.server.host, "127.0.0.1")
    M.assert_equals(config.defaults.server.port, 9123)
    M.assert_equals(config.defaults.server.auto_start, true)
    M.assert_equals(config.defaults.server.mode, "auto")
    M.assert_equals(config.defaults.server.bin, nil)
    M.assert_equals(config.defaults.server.cmd, nil)
    M.assert_equals(config.defaults.server.version, "0.1.0")
    
    M.assert_equals(config.defaults.trigger.debounce_ms, 150)
    M.assert_equals(config.defaults.trigger.enabled, true)
    M.assert_equals(#config.defaults.trigger.filetypes, 0)
    M.assert_equals(config.defaults.trigger.max_lines, 1000)
    
    M.assert_equals(config.defaults.ui.highlight_group, "Comment")
    M.assert_equals(config.defaults.ui.accept_key, "<Tab>")
    M.assert_equals(config.defaults.ui.accept_word_key, "<C-]>")
    M.assert_equals(config.defaults.ui.dismiss_key, "<Esc>")
    
    M.assert_equals(config.defaults.cache.enabled, true)
    M.assert_equals(config.defaults.cache.ttl_ms, 30000)
    
    M.assert_equals(config.defaults.debug, false)
  end)
  
  M.it("should merge options correctly with setup", function()
    config.setup({
      server = { port = 9999, host = "0.0.0.0" },
      trigger = { debounce_ms = 200 },
      debug = true,
    })
    
    M.assert_equals(config.options.server.port, 9999)
    M.assert_equals(config.options.server.host, "0.0.0.0")
    M.assert_equals(config.options.server.auto_start, true)
    M.assert_equals(config.options.server.mode, "auto")
    M.assert_equals(config.options.trigger.debounce_ms, 200)
    M.assert_equals(config.options.debug, true)
  end)
  
  M.it("should deep merge nested tables", function()
    config.setup({
      server = { port = 8888 },
      ui = { highlight_group = "Special" },
    })
    
    M.assert_equals(config.options.server.port, 8888)
    M.assert_equals(config.options.server.host, "127.0.0.1") 
    M.assert_equals(config.options.ui.highlight_group, "Special")
    M.assert_equals(config.options.ui.accept_key, "<Tab>") 
  end)
  
  M.it("should handle empty setup call", function()
    config.setup()
    M.assert_not_nil(config.options)
    M.assert_equals(config.options.server.port, 9123)
  end)
  
  M.it("should handle nil options gracefully", function()
    config.setup(nil)
    M.assert_not_nil(config.options)
    M.assert_type(config.options, "table")
  end)
  
  M.it("should preserve all default values when partial config provided", function()
    config.setup({ debug = true })
    
    
    M.assert_equals(config.options.server.host, "127.0.0.1")
    M.assert_equals(config.options.server.port, 9123)
    M.assert_equals(config.options.trigger.debounce_ms, 150)
    M.assert_equals(config.options.ui.highlight_group, "Comment")
    M.assert_equals(config.options.cache.enabled, true)
    M.assert_equals(config.options.cache.ttl_ms, 30000)
  end)
  
  M.it("should allow overriding all nested values", function()
    config.setup({
      server = {
        host = "192.168.1.1",
        port = 7777,
        auto_start = false,
        mode = "dev",
        bin = "/custom/path",
        cmd = { "/custom/path", "--adapter", "local" },
      },
      trigger = { debounce_ms = 500, enabled = false, filetypes = { "rust", "python" }, max_lines = 500 },
      ui = { highlight_group = "Error", accept_key = "<CR>", accept_word_key = "<C-f>", dismiss_key = "<C-c>" },
      cache = { enabled = false, ttl_ms = 60000 },
      debug = true,
    })
    
    M.assert_equals(config.options.server.host, "192.168.1.1")
    M.assert_equals(config.options.server.port, 7777)
    M.assert_equals(config.options.server.auto_start, false)
    M.assert_equals(config.options.server.mode, "dev")
    M.assert_equals(config.options.server.bin, "/custom/path")
    M.assert_equals(config.options.server.cmd[1], "/custom/path")
    M.assert_equals(config.options.trigger.debounce_ms, 500)
    M.assert_equals(config.options.trigger.enabled, false)
    M.assert_equals(#config.options.trigger.filetypes, 2)
    M.assert_equals(config.options.trigger.max_lines, 500)
    M.assert_equals(config.options.ui.highlight_group, "Error")
    M.assert_equals(config.options.ui.accept_key, "<CR>")
    M.assert_equals(config.options.ui.accept_word_key, "<C-f>")
    M.assert_equals(config.options.ui.dismiss_key, "<C-c>")
    M.assert_equals(config.options.cache.enabled, false)
    M.assert_equals(config.options.cache.ttl_ms, 60000)
    M.assert_equals(config.options.debug, true)
  end)
end)





function M.run_all()
  print("\n" .. string.rep("#", 60))
  print("#" .. string.rep(" ", 18) .. "NSUG TEST SUITE" .. string.rep(" ", 18) .. "#")
  print("#" .. string.rep(" ", 58) .. "#")
  print("#" .. string.rep(" ", 8) .. "Testing config.lua module" .. string.rep(" ", 23) .. "#")
  print(string.rep("#", 60))
  
  
  
  return M.print_summary()
end


if arg and arg[0] and arg[0]:match("config_test%.lua$") then
  M.run_all()
end

return M
