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

function M.assert_contains(str, substr, msg)
  if not str:find(substr, 1, true) then
    error(string.format("%s\n  String: %s\n  Should contain: %s",
      msg or "Assertion failed",
      vim.inspect(str),
      vim.inspect(substr)))
  end
end

function M.print_summary()
  print("\n" .. string.rep("=", 50))
  print(string.format("RESULTS: %d passed, %d failed", passed, failed))
  print(string.rep("=", 50))
  return failed == 0
end


package.path = package.path .. ";./lua/?.lua;./lua/?/init.lua"
local utils = require("nsug.utils")


M.describe("strip_prefix_overlap", function()
  M.it("should handle empty prefix", function()
    local result = utils.strip_prefix_overlap("", "hello world")
    M.assert_equals(result, "hello world", "Empty prefix should return completion as-is")
  end)
  
  M.it("should handle single line prefix with full match", function()
    local result = utils.strip_prefix_overlap("    ", "    print('hello')")
    M.assert_equals(result, "print('hello')", "Should strip leading spaces")
  end)
  
  M.it("should handle multiline prefix - last line match", function()
    local prefix = "fn main() {\n    println!(\"Hello\");\n    "
    local completion = "    let x = 5;"
    local result = utils.strip_prefix_overlap(prefix, completion)
    M.assert_equals(result, "let x = 5;", "Should strip last line of prefix from completion")
  end)
  
  M.it("should handle multiline prefix - no match", function()
    local prefix = "fn main() {\n    "
    local completion = "println!(\"test\");"
    M.assert_equals(utils.strip_prefix_overlap(prefix, completion), "println!(\"test\");")
  end)
  
  M.it("should handle twoSum function completion", function()
    local prefix = "fn two_sum(nums: Vec<i32>, target: i32) -> Vec<i32> {\n    "
    local completion = "    let mut map = HashMap::new();\n    for (i, &num) in nums.iter().enumerate() {\n        let complement = target - num;\n        if let Some(&j) = map.get(&complement) {\n            return vec![j as i32, i as i32];\n        }\n        map.insert(num, i);\n    }\n    vec![]"
    local result = utils.strip_prefix_overlap(prefix, completion)
    M.assert_equals(result:sub(1, 1), "l", "Should start with 'let', not spaces")
    M.assert_contains(result, "HashMap", "Should contain HashMap")
    M.assert_contains(result, "complement", "Should contain complement logic")
  end)
end)


M.describe("strip_suffix_overlap", function()
  M.it("should handle empty suffix", function()
    local result = utils.strip_suffix_overlap("hello world", "")
    M.assert_equals(result, "hello world")
  end)
  
  M.it("should strip overlapping suffix", function()
    local result = utils.strip_suffix_overlap("hello world\n}", "\n}")
    M.assert_equals(result, "hello world")
  end)
  
  M.it("should handle partial overlap", function()
    local result = utils.strip_suffix_overlap("test\n}", "\n}\n")
    M.assert_equals(result, "test")
  end)
end)


M.describe("normalize_completion integration", function()
  local function normalize_completion(prefix, completion, suffix)
    if not completion or completion == "" then
      return ""
    end
    local normalized = utils.strip_prefix_overlap(prefix, completion)
    normalized = utils.strip_suffix_overlap(normalized, suffix)
    if normalized == "" or normalized == "\n" then
      return ""
    end
    return normalized
  end
  
  M.it("should normalize twoSum completion correctly", function()
    local prefix = "fn two_sum(nums: Vec<i32>, target: i32) -> Vec<i32> {\n    "
    local suffix = "\n}"
    local completion = "    let mut map = HashMap::new();\n    for (i, &num) in nums.iter().enumerate() {\n        let complement = target - num;\n        if let Some(&j) = map.get(&complement) {\n            return vec![j as i32, i as i32];\n        }\n        map.insert(num, i);\n    }\n    vec![]"
    
    local result = normalize_completion(prefix, completion, suffix)
    
    
    M.assert_equals(result:sub(1, 1), "l", "Should start with 'let', not spaces")
    
    
    M.assert_equals(result:sub(-1), "]", "Should end with bracket, not newline or brace")
    
    
    M.assert_contains(result, "HashMap", "Should contain HashMap")
    M.assert_contains(result, "complement", "Should contain complement")
    M.assert_contains(result, "enumerate", "Should contain enumerate")
    M.assert_contains(result, "vec!", "Should contain vec! macro")
  end)
  
  M.it("should handle single line completion", function()
    local prefix = "    let x = "
    local suffix = ";"
    local completion = "    let x = 42;"
    
    local result = normalize_completion(prefix, completion, suffix)
    M.assert_equals(result, "42", "Should extract just the value")
  end)
  
  M.it("should handle multiline completion with proper indentation", function()
    local prefix = "fn test() {\n    "
    local suffix = "\n}"
    local completion = "    let a = 1;\n    let b = 2;\n    a + b"
    
    local result = normalize_completion(prefix, completion, suffix)
    M.assert_equals(result:sub(1, 1), "l", "Should start with 'let'")
    M.assert_contains(result, "let a", "Should contain first let")
    M.assert_contains(result, "let b", "Should contain second let")
  end)
end)


M.describe("prefix building logic", function()
  M.it("should build prefix correctly for first line", function()
    local lines = {"fn main() {"}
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
    
    M.assert_equals(prefix, "", "First line, col 0 should give empty prefix")
  end)
  
  M.it("should build prefix correctly for middle of first line", function()
    local lines = {"fn main() {"}
    local row, col = 1, 3
    
    local prefix = ""
    if row <= #lines then
      local current_line_prefix = lines[row]:sub(1, col)
      if row > 1 and prefix ~= "" then
        prefix = prefix .. "\n" .. current_line_prefix
      else
        prefix = current_line_prefix
      end
    end
    
    M.assert_equals(prefix, "fn ", "Should give first 3 characters")
  end)
  
  M.it("should build prefix correctly for second line", function()
    local lines = {"fn main() {", "    println!(\"Hello\");"}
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
    
    M.assert_equals(prefix, "fn main() {\n    ", "Should include first line and 4 spaces from second")
  end)
  
  M.it("should build prefix correctly for twoSum scenario", function()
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
    
    M.assert_contains(prefix, "fn two_sum", "Should contain function signature")
    M.assert_contains(prefix, "    ", "Should contain 4 spaces from second line")
    M.assert_equals(prefix:sub(-4), "    ", "Should end with 4 spaces")
  end)
end)


M.describe("TWO SUM INTEGRATION TEST", function()
  M.it("should correctly process full twoSum completion flow", function()
    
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
    
    
    local suffix = "\n}"
    
    
    local completion = "    let mut map = HashMap::new();\n    for (i, &num) in nums.iter().enumerate() {\n        let complement = target - num;\n        if let Some(&j) = map.get(&complement) {\n            return vec![j as i32, i as i32];\n        }\n        map.insert(num, i);\n    }\n    vec![]"
    
    
    local normalized = utils.strip_prefix_overlap(prefix, completion)
    normalized = utils.strip_suffix_overlap(normalized, suffix)
    
    
    M.assert_equals(normalized:sub(1, 1), "l", "Should start with 'let', not spaces")
    M.assert_contains(normalized, "HashMap::new()", "Should contain HashMap initialization")
    M.assert_contains(normalized, "for (i, &num)", "Should contain for loop")
    M.assert_contains(normalized, "complement", "Should contain complement calculation")
    M.assert_contains(normalized, "map.get(&complement)", "Should contain hashmap lookup")
    M.assert_contains(normalized, "vec![j as i32, i as i32]", "Should contain return statement")
    M.assert_contains(normalized, "map.insert(num, i)", "Should contain insert operation")
    M.assert_contains(normalized, "vec![]", "Should contain empty vec fallback")
    
    
    M.assert_equals(normalized:sub(-1), "]", "Should end with bracket")
    
    print("\n    Generated completion preview:")
    for line in normalized:gmatch("[^\n]+") do
      print("    | " .. line)
    end
  end)
end)

return M