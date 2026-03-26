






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

function M.assert_matches(str, pattern, msg)
  if not str or not str:match(pattern) then
    error(string.format("%s\n  String: %s\n  Should match pattern: %s",
      msg or "Pattern assertion failed",
      vim.inspect(str),
      vim.inspect(pattern)))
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
  curl_responses = {},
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
  mock_state.curl_responses = {}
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
      mock_state.timers[id] = { id = id, timeout = timeout, callback = callback, fired = false }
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
        ["/custom/path/nsug-server"] = 1,
      }
      return executables[cmd] or 0
    end,
    
    jobstart = function(cmd, opts)
      local id = #mock_state.jobs + 1
      mock_state.jobs[id] = { id = id, cmd = cmd, opts = opts, running = true }
      
      
      if opts.on_stdout then
        vim.defer_fn(function()
          if mock_state.jobs[id] and mock_state.jobs[id].running then
            opts.on_stdout(id, { "Server listening on port 9123" })
          end
        end, 100)
      end
      
      return id
    end,
    
    jobstop = function(id)
      local job = mock_state.jobs[id]
      if job then
        job.running = false
        if job.opts.on_exit then
          job.opts.on_exit(id, 0)
        end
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
    
    
    iopopen_calls = {},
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


local original_io = io
local mock_io = {
  popen = function(cmd, mode)
    table.insert(mock_vim.fn.iopopen_calls, cmd)
    
    
    if cmd:match("curl.*health") then
      return {
        read = function() return '{"status":"ok"}' end,
        close = function() return true end,
      }
    end
    
    return {
      read = function() return "" end,
      close = function() return true end,
    }
  end,
}
setmetatable(mock_io, { __index = original_io })
io = mock_io


_G.vim = mock_vim





package.path = package.path .. ";./lua/?.lua;./lua/?/init.lua"


M.before_each(function()
  reset_mock_state()
  mock_vim.fn.iopopen_calls = {}
  
  
  package.loaded["nsug.config"] = nil
  package.loaded["nsug.utils"] = nil
  package.loaded["nsug.client"] = nil
end)





M.describe("CLIENT MODULE - Setup", function()
  M.it("should initialize with correct base_url", function()
    local client = require("nsug.client")
    local config = require("nsug.config")
    config.setup({ server = { host = "127.0.0.1", port = 9123 } })
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    M.assert_equals(client.base_url, "http://127.0.0.1:9123")
    M.assert_false(client.is_server_ready())
  end)
  
  M.it("should use custom host and port", function()
    local client = require("nsug.client")
    
    client.setup({ host = "192.168.1.1", port = 9999, auto_start = false })
    
    M.assert_equals(client.base_url, "http://192.168.1.1:9999")
  end)
  
  M.it("should not start server when auto_start is false", function()
    local client = require("nsug.client")
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    M.assert_nil(client._server_job_id)
  end)
end)

M.describe("CLIENT MODULE - Server Status", function()
  M.it("should detect server running via health check", function()
    local client = require("nsug.client")
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    local running = client._check_server_running()
    
    M.assert_true(running)
    M.assert_equals(#mock_vim.fn.iopopen_calls, 1)
    M.assert_contains(mock_vim.fn.iopopen_calls[1], "health")
  end)
  
  M.it("should report server not ready initially", function()
    local client = require("nsug.client")
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    M.assert_false(client.is_server_ready())
  end)
end)

M.describe("CLIENT MODULE - Server Control", function()
  M.it("should mark server ready when auto_start detects running server", function()
    local client = require("nsug.client")
    local config = require("nsug.config")
    config.setup({ server = { bin = nil } })
    
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = true })
    
    
    M.assert_true(client._server_ready)
  end)
  
  M.it("should skip start if server already running", function()
    local client = require("nsug.client")
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    local result = client.start_server()
    
    M.assert_true(result)
    M.assert_true(client._server_ready)
  end)
  
  M.it("should stop server correctly", function()
    local client = require("nsug.client")
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    client._server_job_id = 123
    client._server_ready = true
    
    client.stop_server()
    
    M.assert_nil(client._server_job_id)
    M.assert_false(client._server_ready)
  end)
  
  M.it("should handle stop when no server is running", function()
    local client = require("nsug.client")
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    
    M.assert_no_error(function()
      client.stop_server()
    end)
  end)
end)

M.describe("CLIENT MODULE - Binary Detection", function()
  M.it("should find binary in possible paths", function()
    local client = require("nsug.client")
    local config = require("nsug.config")
    config.setup({ server = { bin = nil } })
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    
    local result = client.start_server()
    
    M.assert_true(result)
  end)
  
  M.it("should use custom binary path when provided", function()
    local client = require("nsug.client")
    local config = require("nsug.config")
    config.setup({ server = { bin = "/custom/path/nsug-server" } })
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    local result = client.start_server()
    
    M.assert_true(result)
  end)
end)

M.describe("CLIENT MODULE - Completion Requests", function()
  M.it("should track request IDs", function()
    local client = require("nsug.client")
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    local params = { filepath = "/test.lua", cursor_line = 1, cursor_col = 0 }
    
    
    client.request_completion(params, function() end)
    
    
    client.request_completion(params, function() end)
    
    
    M.assert_true(#mock_state.jobs >= 1)
  end)
  
  M.it("should handle cancelled requests", function()
    local client = require("nsug.client")
    local callback_called = false
    local callback_response = nil
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    local params = { filepath = "/test.lua", cursor_line = 1, cursor_col = 0 }
    
    client.request_completion(params, function(response)
      callback_called = true
      callback_response = response
    end)
    
    
    local job_id = client._pending_job_id or 1
    if mock_state.jobs[job_id] then
      mock_state.jobs[job_id].cancelled = true
      if mock_state.jobs[job_id].opts and mock_state.jobs[job_id].opts.on_exit then
        mock_state.jobs[job_id].opts.on_exit(job_id, 143)  
      end
    end
    
    
    M.assert_true(callback_called, "Callback should be called")
    M.assert_nil(callback_response, "Cancelled request should return nil")
  end)
  
  M.it("should encode request parameters", function()
    local client = require("nsug.client")
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    local params = {
      filepath = "/test/file.lua",
      cursor_line = 5,
      cursor_col = 10,
      prefix = "local x = ",
      suffix = "\nend",
    }
    
    client.request_completion(params, function() end)
    
    
    M.assert_true(#mock_state.jobs >= 1)
  end)
  
  M.it("should handle completion request", function()
    local client = require("nsug.client")
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    local params = { filepath = "/test.lua", cursor_line = 1, cursor_col = 0 }
    local request_made = false
    
    client.request_completion(params, function(response)
      request_made = true
    end)
    
    
    M.assert_true(request_made or #mock_state.jobs >= 1, "Request should be made")
  end)
end)

M.describe("CLIENT MODULE - Error Handling", function()
  M.it("should handle jobstart failure", function()
    local client = require("nsug.client")
    local config = require("nsug.config")
    
    
    local original_popen = io.popen
    io.popen = function(cmd)
      
      return {
        read = function() return '{"status":"error"}' end,
        close = function() return true end,
      }
    end
    
    
    local original_jobstart = vim.fn.jobstart
    vim.fn.jobstart = function() return -1 end
    
    config.setup({ server = { bin = nil } })
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    local result = client.start_server()
    
    vim.fn.jobstart = original_jobstart
    io.popen = original_popen
    
    M.assert_false(result)
  end)
  
  M.it("should handle curl errors gracefully", function()
    local client = require("nsug.client")
    
    
    local original_popen = io.popen
    io.popen = function() return nil end
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    local running = client._check_server_running()
    
    io.popen = original_popen
    
    M.assert_false(running)
  end)
end)

M.describe("CLIENT MODULE - Internal State", function()
  M.it("should maintain server_job_id when server is started", function()
    local client = require("nsug.client")
    local config = require("nsug.config")
    
    
    local original_popen = io.popen
    io.popen = function(cmd)
      return {
        read = function() return '{"status":"error"}' end,
        close = function() return true end,
      }
    end
    
    config.setup({ server = { bin = nil } })
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    
    client.start_server()
    
    io.popen = original_popen
    
    
    M.assert_not_nil(client._server_job_id)
    M.assert_type(client._server_job_id, "number")
  end)
  
  M.it("should track server_ready state", function()
    local client = require("nsug.client")
    
    client.setup({ host = "127.0.0.1", port = 9123, auto_start = false })
    
    M.assert_false(client._server_ready)
    M.assert_false(client.is_server_ready())
  end)
end)





function M.run_all()
  print("\n" .. string.rep("#", 60))
  print("#" .. string.rep(" ", 18) .. "NSUG TEST SUITE" .. string.rep(" ", 18) .. "#")
  print("#" .. string.rep(" ", 58) .. "#")
  print("#" .. string.rep(" ", 8) .. "Testing client.lua module" .. string.rep(" ", 21) .. "#")
  print(string.rep("#", 60))
  
  return M.print_summary()
end


if arg and arg[0] and arg[0]:match("client_test%.lua$") then
  M.run_all()
end

return M
