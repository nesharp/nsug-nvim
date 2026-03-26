local M = {}


local tests = {}
local passed = 0
local failed = 0

function M.describe(name, fn)
  print("\n" .. string.rep("=", 50))
  print("TEST SUITE: " .. name)
  print(string.rep("=", 50))
  fn()
end

function M.it(name, fn)
  local ok, err = pcall(fn)
  if ok then
    passed = passed + 1
    print("  ✓ " .. name)
  else
    failed = failed + 1
    print("  ✗ " .. name)
    print("    Error: " .. tostring(err))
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

function M.assert_true(value, msg)
  if not value then
    error(msg or "Expected true, got false")
  end
end

function M.print_summary()
  print("\n" .. string.rep("=", 50))
  print(string.format("RESULTS: %d passed, %d failed", passed, failed))
  print(string.rep("=", 50))
  return failed == 0
end


local mock_vim = {
  api = {
    nvim_create_namespace = function(name) return 1 end,
    nvim_get_current_buf = function() return 1 end,
    nvim_win_get_cursor = function() return {2, 4} end, 
    nvim_buf_set_extmark = function() return 1 end,
    nvim_buf_clear_namespace = function() end,
    nvim_get_current_win = function() return 1 end,
    nvim_buf_get_lines = function() return {"test"} end,
    nvim_buf_set_lines = function() end,
    nvim_buf_set_text = function() end,
    nvim_win_set_cursor = function() end,
  },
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
      return result
    end

    for line in str:gmatch("[^" .. sep .. "]+") do
      table.insert(result, line)
    end
    return result
  end,
  keymap = {
    set = function() end,
    del = function() end,
  },
  notify = function() end,
  inspect = function(val) return tostring(val) end,
  log = { levels = { DEBUG = 0, INFO = 1, WARN = 2, ERROR = 3 } },
  fn = {
    timer_start = function() return 1 end,
    timer_stop = function() end,
    expand = function() return "/test/file.rs" end,
    stdpath = function() return "/tmp" end,
    executable = function() return 1 end,
    jobstart = function() return 1 end,
    jobstop = function() end,
    nvim_replace_termcodes = function(s) return s end,
    nvim_buf_line_count = function() return 10 end,
  },
  api = {
    nvim_create_augroup = function() return 1 end,
    nvim_create_autocmd = function() end,
    nvim_get_current_buf = function() return 1 end,
    nvim_buf_get_lines = function() 
      return {"fn two_sum(nums: Vec<i32>, target: i32) -> Vec<i32> {", "    "}
    end,
    nvim_win_get_cursor = function() return {2, 4} end,
    nvim_get_current_win = function() return 1 end,
    nvim_buf_clear_namespace = function() end,
    nvim_buf_set_extmark = function() return 1 end,
    nvim_buf_set_text = function() end,
    nvim_create_namespace = function() return 1 end,
    nvim_feedkeys = function() end,
    nvim_buf_line_count = function() return 2 end,
  },
  bo = { filetype = "rust" },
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
  schedule = function(fn) fn() end,
}


local original_vim = _G.vim or {}
mock_vim.api = setmetatable(mock_vim.api or {}, { __index = original_vim.api or {} })
mock_vim.fn = setmetatable(mock_vim.fn or {}, { __index = original_vim.fn or {} })
mock_vim.keymap = setmetatable(mock_vim.keymap or {}, { __index = original_vim.keymap or {} })
mock_vim.log = setmetatable(mock_vim.log or {}, { __index = original_vim.log or {} })
setmetatable(mock_vim, { __index = original_vim })
_G.vim = mock_vim


package.path = package.path .. ";./lua/?.lua;./lua/?/init.lua"
local config = require("nsug.config")
config.options = {
  debug = false,
  trigger = {
    enabled = true,
    debounce_ms = 150,
    max_lines = 1000,
    filetypes = {},
  },
  cache = {
    enabled = true,
    ttl_ms = 30000,
  },
  ui = {
    highlight_group = "Comment",
    accept_key = "<Tab>",
    accept_word_key = "<C-]>",
    dismiss_key = "<Esc>",
  },
  server = {
    host = "127.0.0.1",
    port = 8787,
    bin = nil,
    auto_start = true,
  },
}

local utils = require("nsug.utils")


M.describe("Trigger prefix building", function()
  M.it("should build prefix for twoSum function", function()
    local lines = {"fn two_sum(nums: Vec<i32>, target: i32) -> Vec<i32> {", "    "}
    local row, col = 2, 4
    
    local prefix = table.concat(vim.list_slice(lines, 1, row - 1), "\n")
    if row <= #lines then
      local current_line_prefix = lines[row]:sub(1, col)
      if row > 1 and prefix ~= "" then
        prefix = prefix .. "\n" .. current_line_prefix
      else
        prefix = current_line_prefix
      end
    end
    
    M.assert_equals(prefix, "fn two_sum(nums: Vec<i32>, target: i32) -> Vec<i32> {\n    ")
    M.assert_equals(#prefix:match(".*\n( *)$"), 4, "Should have 4 spaces after newline")
  end)
  
  M.it("should build suffix correctly", function()
    local lines = {"fn two_sum(nums: Vec<i32>, target: i32) -> Vec<i32> {", "    "}
    local row, col = 2, 4
    
    local suffix = ""
    if row <= #lines then
      suffix = lines[row]:sub(col + 1)
      if row < #lines then
        suffix = suffix .. "\n" .. table.concat(vim.list_slice(lines, row + 1), "\n")
      end
    end
    
    M.assert_equals(suffix, "")
  end)
  
  M.it("should handle multiline suffix", function()
    local lines = {"fn main() {", "    ", "}"}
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


M.describe("Ghost text display", function()
  M.it("should split multiline completion correctly", function()
    local completion = "let x = 5;\nlet y = 10;\nx + y"
    local lines = {}
    for line in completion:gmatch("[^\n]+") do
      table.insert(lines, line)
    end
    
    M.assert_equals(#lines, 3)
    M.assert_equals(lines[1], "let x = 5;")
    M.assert_equals(lines[2], "let y = 10;")
    M.assert_equals(lines[3], "x + y")
  end)
  
  M.it("should handle single line completion", function()
    local completion = "println!(\"hello\");"
    local lines = {}
    for line in completion:gmatch("[^\n]+") do
      table.insert(lines, line)
    end
    
    M.assert_equals(#lines, 1)
    M.assert_equals(lines[1], "println!(\"hello\");")
  end)
  
  M.it("should handle completion with empty lines", function()
    local completion = "line1\n\nline3"
    local lines = vim.split(completion, "\n", {plain = true})
    
    M.assert_equals(#lines, 3)
    M.assert_equals(lines[1], "line1")
    M.assert_equals(lines[2], "")
    M.assert_equals(lines[3], "line3")
  end)
end)


M.describe("Full integration flow", function()
  M.it("should process twoSum request correctly", function()
    
    local lines = {
      "fn two_sum(nums: Vec<i32>, target: i32) -> Vec<i32> {",
      "    "
    }
    local row, col = 2, 4
    
    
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
    
    
    local suffix = ""
    if row <= #lines then
      suffix = lines[row]:sub(col + 1)
      if row < #lines then
        suffix = suffix .. "\n" .. table.concat(vim.list_slice(lines, row + 1), "\n")
      end
    end
    
    
    local completion = "    let mut map = HashMap::new();\n    for (i, &num) in nums.iter().enumerate() {\n        let complement = target - num;\n        if let Some(&j) = map.get(&complement) {\n            return vec![j as i32, i as i32];\n        }\n        map.insert(num, i);\n    }\n    vec![]"
    
    
    local normalized = utils.strip_prefix_overlap(prefix, completion)
    normalized = utils.strip_suffix_overlap(normalized, suffix)
    
    
    M.assert_true(#normalized > 0, "Normalized completion should not be empty")
    M.assert_equals(normalized:sub(1, 1), "l", "Should start with 'let'")
    
    
    local display_lines = vim.split(normalized, "\n", {plain = true})
    M.assert_true(#display_lines >= 8, "Should have at least 8 lines of code")
    
    print("\n    Full twoSum completion:")
    for i, line in ipairs(display_lines) do
      print(string.format("    %2d | %s", i, line))
    end
  end)
end)


M.describe("Edge cases", function()
  M.it("should handle empty completion", function()
    local prefix = "fn test() {\n    "
    local completion = ""
    local suffix = "\n}"
    
    local normalized = utils.strip_prefix_overlap(prefix, completion)
    normalized = utils.strip_suffix_overlap(normalized, suffix)
    
    M.assert_equals(normalized, "")
  end)
  
  M.it("should handle completion that equals prefix", function()
    local prefix = "    "
    local completion = "    "
    local suffix = ""
    
    local normalized = utils.strip_prefix_overlap(prefix, completion)
    normalized = utils.strip_suffix_overlap(normalized, suffix)
    
    M.assert_equals(normalized, "")
  end)
  
  M.it("should handle completion with only newlines", function()
    local prefix = "fn test() {\n    "
    local completion = "\n\n\n"
    local suffix = "\n}"
    
    local normalized = utils.strip_prefix_overlap(prefix, completion)
    normalized = utils.strip_suffix_overlap(normalized, suffix)
    
    
    M.assert_true(normalized == "" or normalized:match("^\n*$"))
  end)
  
  M.it("should handle very long completion", function()
    local prefix = "fn test() {\n    "
    local completion = "let x = 1;\n"
    for i = 1, 100 do
      completion = completion .. "    println!(\"" .. i .. "\");\n"
    end
    local suffix = "\n}"
    
    local normalized = utils.strip_prefix_overlap(prefix, completion)
    normalized = utils.strip_suffix_overlap(normalized, suffix)
    
    local lines = vim.split(normalized, "\n", {plain = true})
    M.assert_true(#lines >= 100, "Should have at least 100 lines")
  end)
end)

return M
