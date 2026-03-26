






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
  client_setup_called = false,
  ghost_setup_called = false,
  trigger_setup_called = false,
  server_started = false,
  server_stopped = false,
  cache_cleared = false,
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
  mock_state.client_setup_called = false
  mock_state.ghost_setup_called = false
  mock_state.trigger_setup_called = false
  mock_state.server_started = false
  mock_state.server_stopped = false
  mock_state.cache_cleared = false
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






package.loaded["nsug.config"] = {
  defaults = {
    server = { host = "127.0.0.1", port = 9123, auto_start = true, bin = nil },
    trigger = { debounce_ms = 150, enabled = true, filetypes = {}, max_lines = 1000 },
    ui = { highlight_group = "Comment", accept_key = "<Tab>", accept_word_key = "<C-]>", dismiss_key = "<Esc>" },
    cache = { enabled = true, ttl_ms = 30000 },
    debug = false,
  },
  options = {},
  setup = function(opts)
    package.loaded["nsug.config"].options = vim.tbl_deep_extend("force", {}, 
      package.loaded["nsug.config"].defaults, opts or {})
  end,
}


package.loaded["nsug.client"] = {
  setup = function(server_opts)
    mock_state.client_setup_called = true
    if server_opts.auto_start then
      mock_state.server_started = true
    end
  end,
  start_server = function()
    mock_state.server_started = true
    return true
  end,
  stop_server = function()
    mock_state.server_stopped = true
  end,
  is_server_ready = function()
    return mock_state.server_started
  end,
  request_completion = function() end,
}


package.loaded["nsug.ghost"] = {
  setup = function(ui_opts)
    mock_state.ghost_setup_called = true
  end,
  show = function() end,
  clear = function() end,
  accept = function() end,
  accept_word = function() end,
  current_text = nil,
}


package.loaded["nsug.trigger"] = {
  setup = function(trigger_opts)
    mock_state.trigger_setup_called = true
  end,
  on_change = function() end,
  clear_cache = function()
    mock_state.cache_cleared = true
  end,
}


package.loaded["nsug.utils"] = {
  log_state = function() end,
  debug = function() end,
  info = function(msg)
    table.insert(mock_state.notifications, { msg = msg, level = vim.log.levels.INFO })
  end,
  warn = function() end,
  error = function() end,
  should_trigger = function() return true end,
  is_valid_filetype = function() return true end,
}





package.path = package.path .. ";./lua/?.lua;./lua/?/init.lua"


M.before_each(function()
  reset_mock_state()
  
  
  mock_state.client_setup_called = false
  mock_state.ghost_setup_called = false
  mock_state.trigger_setup_called = false
  mock_state.server_started = false
  mock_state.server_stopped = false
  mock_state.cache_cleared = false
  
  
  package.loaded["nsug"] = nil
end)





M.describe("INIT MODULE - Setup", function()
  M.it("should initialize all submodules", function()
    local nsug = require("nsug")
    
    nsug.setup({})
    
    M.assert_true(mock_state.client_setup_called, "Client setup should be called")
    M.assert_true(mock_state.ghost_setup_called, "Ghost setup should be called")
    M.assert_true(mock_state.trigger_setup_called, "Trigger setup should be called")
  end)
  
  M.it("should pass config options to all modules", function()
    local nsug = require("nsug")
    local config = require("nsug.config")
    
    nsug.setup({
      server = { port = 9999 },
      trigger = { debounce_ms = 200 },
      ui = { highlight_group = "Special" },
    })
    
    M.assert_equals(config.options.server.port, 9999)
    M.assert_equals(config.options.trigger.debounce_ms, 200)
    M.assert_equals(config.options.ui.highlight_group, "Special")
  end)
  
  M.it("should start server when auto_start is true", function()
    local nsug = require("nsug")
    
    nsug.setup({
      server = { auto_start = true },
    })
    
    M.assert_true(mock_state.server_started, "Server should be started")
  end)
  
  M.it("should not start server when auto_start is false", function()
    local nsug = require("nsug")
    mock_state.server_started = false
    
    nsug.setup({
      server = { auto_start = false },
    })
    
    M.assert_false(mock_state.server_started, "Server should not be started")
  end)
  
  M.it("should handle empty setup call", function()
    local nsug = require("nsug")
    
    M.assert_no_error(function()
      nsug.setup()
    end)
    
    M.assert_true(mock_state.client_setup_called)
    M.assert_true(mock_state.ghost_setup_called)
    M.assert_true(mock_state.trigger_setup_called)
  end)
  
  M.it("should handle nil options", function()
    local nsug = require("nsug")
    
    M.assert_no_error(function()
      nsug.setup(nil)
    end)
    
    M.assert_true(mock_state.client_setup_called)
  end)
end)

M.describe("INIT MODULE - Stop", function()
  M.it("should stop server", function()
    local nsug = require("nsug")
    
    nsug.setup({ server = { auto_start = true } })
    M.assert_true(mock_state.server_started)
    
    nsug.stop()
    
    M.assert_true(mock_state.server_stopped, "Server should be stopped")
  end)
  
  M.it("should notify when stopped", function()
    local nsug = require("nsug")
    
    nsug.setup({})
    nsug.stop()
    
    local found_stop_notification = false
    for _, notif in ipairs(mock_state.notifications) do
      if notif.msg:match("stopped") then
        found_stop_notification = true
        break
      end
    end
    
    M.assert_true(found_stop_notification, "Should notify when stopped")
  end)
  
  M.it("should handle stop when not started", function()
    local nsug = require("nsug")
    
    M.assert_no_error(function()
      nsug.stop()
    end)
  end)
end)

M.describe("INIT MODULE - Cache Management", function()
  M.it("should clear cache when requested", function()
    local nsug = require("nsug")
    
    nsug.setup({})
    nsug.clear_cache()
    
    M.assert_true(mock_state.cache_cleared, "Cache should be cleared")
  end)
  
  M.it("should notify when cache is cleared", function()
    local nsug = require("nsug")
    
    nsug.setup({})
    nsug.clear_cache()
    
    local found_cache_notification = false
    for _, notif in ipairs(mock_state.notifications) do
      if notif.msg:match("cache") then
        found_cache_notification = true
        break
      end
    end
    
    M.assert_true(found_cache_notification, "Should notify when cache cleared")
  end)
  
  M.it("should handle clear_cache when trigger has no clear_cache", function()
    
    local original_clear_cache = package.loaded["nsug.trigger"].clear_cache
    package.loaded["nsug.trigger"].clear_cache = nil
    
    local nsug = require("nsug")
    
    M.assert_no_error(function()
      nsug.setup({})
      nsug.clear_cache()
    end)
    
    
    package.loaded["nsug.trigger"].clear_cache = original_clear_cache
  end)
end)

M.describe("INIT MODULE - Integration", function()
  M.it("should have all public functions", function()
    local nsug = require("nsug")
    
    M.assert_type(nsug.setup, "function", "Should have setup function")
    M.assert_type(nsug.stop, "function", "Should have stop function")
    M.assert_type(nsug.clear_cache, "function", "Should have clear_cache function")
  end)
  
  M.it("should maintain module state", function()
    local nsug = require("nsug")
    local config = require("nsug.config")
    
    nsug.setup({ debug = true })
    
    M.assert_equals(config.options.debug, true)
  end)
  
  M.it("should handle multiple setup calls", function()
    local nsug = require("nsug")
    local config = require("nsug.config")
    
    nsug.setup({ server = { port = 1111 } })
    nsug.setup({ server = { port = 2222 } })
    
    M.assert_equals(config.options.server.port, 2222)
  end)
  
  M.it("should integrate with all submodules correctly", function()
    local nsug = require("nsug")
    
    
    nsug.setup({
      server = { host = "0.0.0.0", port = 8888, auto_start = false },
      trigger = { debounce_ms = 300, enabled = false },
      ui = { accept_key = "<CR>" },
      debug = true,
    })
    
    M.assert_true(mock_state.client_setup_called)
    M.assert_true(mock_state.ghost_setup_called)
    M.assert_true(mock_state.trigger_setup_called)
    M.assert_false(mock_state.server_started)
  end)
end)

M.describe("INIT MODULE - Edge Cases", function()
  M.it("should handle rapid setup/stop cycles", function()
    local nsug = require("nsug")
    
    for i = 1, 5 do
      nsug.setup({ server = { auto_start = true } })
      nsug.stop()
    end
    
    M.assert_true(mock_state.server_stopped)
  end)
  
  M.it("should handle setup with all defaults", function()
    local nsug = require("nsug")
    local config = require("nsug.config")
    
    nsug.setup({})
    
    
    M.assert_equals(config.options.server.host, "127.0.0.1")
    M.assert_equals(config.options.server.port, 9123)
    M.assert_equals(config.options.trigger.debounce_ms, 150)
    M.assert_equals(config.options.ui.highlight_group, "Comment")
  end)
  
  M.it("should handle deeply nested config", function()
    local nsug = require("nsug")
    local config = require("nsug.config")
    
    nsug.setup({
      server = {
        host = "192.168.1.1",
        port = 7777,
        auto_start = false,
        bin = "/custom/path",
      },
      trigger = {
        debounce_ms = 500,
        enabled = false,
        filetypes = { "rust", "python", "lua" },
        max_lines = 500,
      },
      ui = {
        highlight_group = "Error",
        accept_key = "<CR>",
        accept_word_key = "<C-f>",
        dismiss_key = "<C-c>",
      },
      cache = {
        enabled = false,
        ttl_ms = 60000,
      },
      debug = true,
    })
    
    M.assert_equals(config.options.server.host, "192.168.1.1")
    M.assert_equals(config.options.server.port, 7777)
    M.assert_equals(config.options.trigger.debounce_ms, 500)
    M.assert_equals(#config.options.trigger.filetypes, 3)
    M.assert_equals(config.options.ui.accept_key, "<CR>")
    M.assert_equals(config.options.cache.enabled, false)
    M.assert_equals(config.options.debug, true)
  end)
end)





function M.run_all()
  print("\n" .. string.rep("#", 60))
  print("#" .. string.rep(" ", 18) .. "NSUG TEST SUITE" .. string.rep(" ", 18) .. "#")
  print("#" .. string.rep(" ", 58) .. "#")
  print("#" .. string.rep(" ", 8) .. "Testing init.lua module" .. string.rep(" ", 23) .. "#")
  print(string.rep("#", 60))
  
  return M.print_summary()
end


if arg and arg[0] and arg[0]:match("init_test%.lua$") then
  M.run_all()
end

return M
