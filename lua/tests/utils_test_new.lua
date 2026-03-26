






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
  debug_mode = false,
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
  mock_state.debug_mode = false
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
    
    nvim_buf_line_count = function(buf)
      
      local buf_id = buf == 0 and mock_state.current_buf or buf
      local lines = mock_state.lines[buf_id] or { "" }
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
    
    getcwd = function()
      return "/test/workspace"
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
  options = {
    debug = false,
    trigger = {
      enabled = true,
      filetypes = {},
      max_lines = 1000,
    },
  },
}





package.path = package.path .. ";./lua/?.lua;./lua/?/init.lua"


M.before_each(function()
  reset_mock_state()
  
  
  package.loaded["nsug.config"].options = {
    debug = false,
    trigger = {
      enabled = true,
      filetypes = {},
      max_lines = 1000,
    },
  }
  
  
  package.loaded["nsug.utils"] = nil
end)





M.describe("UTILS MODULE - Text Utilities", function()
  M.it("should preview text with limit", function()
    local utils = require("nsug.utils")
    
    local short = utils.preview_text("hello", 100)
    M.assert_equals(short, "hello")
    
    local long = utils.preview_text(string.rep("a", 200), 50)
    M.assert_equals(#long, 53) 
    M.assert_contains(long, "...")
  end)
  
  M.it("should handle nil in preview_text", function()
    local utils = require("nsug.utils")
    
    local result = utils.preview_text(nil, 100)
    M.assert_equals(result, "nil")
  end)
  
  M.it("should replace newlines in preview", function()
    local utils = require("nsug.utils")
    
    local result = utils.preview_text("line1\nline2\nline3", 100)
    M.assert_not_contains(result, "\n")
    M.assert_contains(result, "\\n")
  end)
  
  M.it("should inspect values", function()
    local utils = require("nsug.utils")
    
    local str = utils.inspect({ a = 1, b = 2 })
    M.assert_type(str, "string")
    M.assert_contains(str, "a")
    M.assert_contains(str, "b")
  end)
end)

M.describe("UTILS MODULE - Mask Secret", function()
  M.it("should mask short secrets completely", function()
    local utils = require("nsug.utils")
    
    local masked = utils.mask_secret("abc")
    M.assert_equals(masked, "***")
  end)
  
  M.it("should mask long secrets partially", function()
    local utils = require("nsug.utils")
    
    local masked = utils.mask_secret("mysecretkey123")
    M.assert_equals(#masked, 14)
    M.assert_equals(masked:sub(1, 3), "mys")
    M.assert_equals(masked:sub(-3), "123")
    M.assert_contains(masked, "*")
  end)
  
  M.it("should handle nil secret", function()
    local utils = require("nsug.utils")
    
    local masked = utils.mask_secret(nil)
    M.assert_equals(masked, "none")
  end)
  
  M.it("should handle empty secret", function()
    local utils = require("nsug.utils")
    
    local masked = utils.mask_secret("")
    M.assert_equals(masked, "none")
  end)
end)

M.describe("UTILS MODULE - Logging", function()
  M.it("should log debug messages when debug enabled", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.options.debug = true
    utils.debug("test debug message")
    
    local found = false
    for _, notif in ipairs(mock_state.notifications) do
      if notif.msg:match("test debug") then
        found = true
        break
      end
    end
    
    M.assert_true(found, "Debug message should be logged")
  end)
  
  M.it("should not log debug when debug disabled", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.options.debug = false
    local count_before = #mock_state.notifications
    
    utils.debug("should not appear")
    
    M.assert_equals(#mock_state.notifications, count_before)
  end)
  
  M.it("should log info messages", function()
    local utils = require("nsug.utils")
    
    utils.info("test info")
    
    local found = false
    for _, notif in ipairs(mock_state.notifications) do
      if notif.msg:match("test info") then
        found = true
        break
      end
    end
    
    M.assert_true(found)
  end)
  
  M.it("should log warn messages", function()
    local utils = require("nsug.utils")
    
    utils.warn("test warning")
    
    local found = false
    for _, notif in ipairs(mock_state.notifications) do
      if notif.msg:match("test warning") then
        found = true
        break
      end
    end
    
    M.assert_true(found)
  end)
  
  M.it("should log error messages", function()
    local utils = require("nsug.utils")
    
    utils.error("test error")
    
    local found = false
    for _, notif in ipairs(mock_state.notifications) do
      if notif.msg:match("test error") then
        found = true
        break
      end
    end
    
    M.assert_true(found)
  end)
  
  M.it("should log state with inspect", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    
    config.options.debug = true
    
    utils.log_state("test label", { key = "value" })
    
    local found = false
    for _, notif in ipairs(mock_state.notifications) do
      if notif.msg:match("test label") and notif.msg:match("key") then
        found = true
        break
      end
    end
    
    M.assert_true(found)
  end)
end)

M.describe("UTILS MODULE - Filetype Validation", function()
  M.it("should allow all filetypes when list is empty", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.options.trigger.filetypes = {}
    mock_state.filetypes[1] = "rust"
    
    M.assert_true(utils.is_valid_filetype())
  end)
  
  M.it("should allow matching filetype", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.options.trigger.filetypes = { "rust", "python" }
    mock_state.filetypes[1] = "rust"
    
    M.assert_true(utils.is_valid_filetype())
  end)
  
  M.it("should reject non-matching filetype", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.options.trigger.filetypes = { "rust", "python" }
    mock_state.filetypes[1] = "javascript"
    
    M.assert_false(utils.is_valid_filetype())
  end)
end)

M.describe("UTILS MODULE - Should Trigger", function()
  M.it("should trigger when enabled", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.options.trigger.enabled = true
    config.options.trigger.max_lines = 1000
    mock_state.lines[1] = { "line1", "line2" }
    
    M.assert_true(utils.should_trigger())
  end)
  
  M.it("should not trigger when disabled", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.options.trigger.enabled = false
    
    M.assert_false(utils.should_trigger())
  end)
  
  M.it("should not trigger for large buffers", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.options.trigger.enabled = true
    config.options.trigger.max_lines = 10
    
    local large_lines = {}
    for i = 1, 100 do
      table.insert(large_lines, "line " .. i)
    end
    mock_state.lines[1] = large_lines
    
    M.assert_false(utils.should_trigger())
  end)
  
  M.it("should not trigger for invalid filetype", function()
    local utils = require("nsug.utils")
    local config = require("nsug.config")
    
    config.options.trigger.enabled = true
    config.options.trigger.filetypes = { "rust" }
    mock_state.filetypes[1] = "javascript"
    
    M.assert_false(utils.should_trigger())
  end)
end)

M.describe("UTILS MODULE - Strip Suffix Overlap", function()
  M.it("should strip overlapping suffix", function()
    local utils = require("nsug.utils")
    
    local result = utils.strip_suffix_overlap("hello world", " world")
    M.assert_equals(result, "hello")
  end)
  
  M.it("should handle empty completion", function()
    local utils = require("nsug.utils")
    
    local result = utils.strip_suffix_overlap("", "suffix")
    M.assert_equals(result, "")
  end)
  
  M.it("should handle empty suffix", function()
    local utils = require("nsug.utils")
    
    local result = utils.strip_suffix_overlap("hello", "")
    M.assert_equals(result, "hello")
  end)
  
  M.it("should handle nil completion", function()
    local utils = require("nsug.utils")
    
    local result = utils.strip_suffix_overlap(nil, "suffix")
    M.assert_equals(result, "")
  end)
  
  M.it("should handle no overlap", function()
    local utils = require("nsug.utils")
    
    local result = utils.strip_suffix_overlap("hello", "world")
    M.assert_equals(result, "hello")
  end)
  
  M.it("should handle partial overlap", function()
    local utils = require("nsug.utils")
    
    local result = utils.strip_suffix_overlap("test\n}", "\n}\n")
    M.assert_equals(result, "test")
  end)
end)

M.describe("UTILS MODULE - Strip Prefix Overlap", function()
  M.it("should strip overlapping prefix", function()
    local utils = require("nsug.utils")
    
    local result = utils.strip_prefix_overlap("    ", "    print")
    M.assert_equals(result, "print")
  end)
  
  M.it("should handle empty prefix", function()
    local utils = require("nsug.utils")
    
    local result = utils.strip_prefix_overlap("", "hello")
    M.assert_equals(result, "hello")
  end)
  
  M.it("should handle empty completion", function()
    local utils = require("nsug.utils")
    
    local result = utils.strip_prefix_overlap("prefix", "")
    M.assert_equals(result, "")
  end)
  
  M.it("should handle nil values", function()
    local utils = require("nsug.utils")
    
    local result = utils.strip_prefix_overlap(nil, "hello")
    M.assert_equals(result, "hello")
    
    result = utils.strip_prefix_overlap("prefix", nil)
    M.assert_equals(result, "")
  end)
  
  M.it("should handle multiline prefix - last line match", function()
    local utils = require("nsug.utils")
    
    local prefix = "fn main() {\n    "
    local completion = "    println!();"
    
    local result = utils.strip_prefix_overlap(prefix, completion)
    M.assert_equals(result, "println!();")
  end)
  
  M.it("should handle multiline prefix - no match", function()
    local utils = require("nsug.utils")
    
    local prefix = "fn main() {\n"
    local completion = "    test();"
    
    local result = utils.strip_prefix_overlap(prefix, completion)
    M.assert_equals(result, "    test();")
  end)
  
  M.it("should handle twoSum scenario", function()
    local utils = require("nsug.utils")
    
    local prefix = "fn two_sum(nums: Vec<i32>, target: i32) -> Vec<i32> {\n    "
    local completion = "    let mut map = HashMap::new();"
    
    local result = utils.strip_prefix_overlap(prefix, completion)
    M.assert_equals(result:sub(1, 1), "l")
    M.assert_equals(result, "let mut map = HashMap::new();")
  end)
end)

M.describe("UTILS MODULE - Truncate Text", function()
  M.it("should return text as-is", function()
    local utils = require("nsug.utils")
    
    local result = utils.truncate_text("hello world", 10)
    M.assert_equals(result, "hello world")
  end)
  
  M.it("should handle nil text", function()
    local utils = require("nsug.utils")
    
    local result = utils.truncate_text(nil, 10)
    M.assert_equals(result, "")
  end)
end)

M.describe("UTILS MODULE - Edge Cases", function()
  M.it("should handle special characters in text", function()
    local utils = require("nsug.utils")
    
    local result = utils.preview_text("hello\tworld\n test\r\n", 100)
    M.assert_type(result, "string")
  end)
  
  M.it("should handle unicode in preview", function()
    local utils = require("nsug.utils")
    
    local result = utils.preview_text("hello 🌍 world", 100)
    M.assert_contains(result, "🌍")
  end)
  
  M.it("should handle very long text in preview", function()
    local utils = require("nsug.utils")
    
    local long_text = string.rep("a", 10000)
    local result = utils.preview_text(long_text, 100)
    
    M.assert_true(#result <= 103) 
    M.assert_contains(result, "...")
  end)
  
  M.it("should handle tables in inspect", function()
    local utils = require("nsug.utils")
    
    local nested = { a = { b = { c = 1 } } }
    local result = utils.inspect(nested)
    
    M.assert_type(result, "string")
  end)
  
  M.it("should handle circular references gracefully in inspect", function()
    local utils = require("nsug.utils")
    
    local tbl = { a = 1 }
    tbl.self = tbl
    
    local result = utils.inspect(tbl)
    M.assert_type(result, "string")
  end)
end)





function M.run_all()
  print("\n" .. string.rep("#", 60))
  print("#" .. string.rep(" ", 18) .. "NSUG TEST SUITE" .. string.rep(" ", 18) .. "#")
  print("#" .. string.rep(" ", 58) .. "#")
  print("#" .. string.rep(" ", 8) .. "Testing utils.lua module" .. string.rep(" ", 22) .. "#")
  print(string.rep("#", 60))
  
  return M.print_summary()
end


if arg and arg[0] and arg[0]:match("utils_test_new%.lua$") then
  M.run_all()
end

return M
