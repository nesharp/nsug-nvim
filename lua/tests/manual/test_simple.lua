#!/usr/bin/env luajit


local passed = 0
local failed = 0

local function describe(name, fn)
  print("\n" .. string.rep("=", 60))
  print("TEST SUITE: " .. name)
  print(string.rep("=", 60))
  fn()
end

local function it(name, fn)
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

local function assert_equals(actual, expected, msg)
  if actual ~= expected then
    error(string.format("%s\n  Expected: %q\n  Actual: %q", 
      msg or "Assertion failed", 
      tostring(expected), 
      tostring(actual)))
  end
end

local function assert_contains(str, substr, msg)
  if not str:find(substr, 1, true) then
    error(string.format("%s\n  String: %q\n  Should contain: %q",
      msg or "Assertion failed",
      str,
      substr))
  end
end


local function strip_prefix_overlap(prefix, completion)
  if not prefix or prefix == "" or not completion or completion == "" then
    return completion or ""
  end

  
  local prefix_lines = {}
  for line in prefix:gmatch("[^\n]*") do
    table.insert(prefix_lines, line)
  end
  
  if prefix_lines[#prefix_lines] == "" then
    table.remove(prefix_lines)
  end
  
  local last_prefix_line = prefix_lines[#prefix_lines] or ""
  
  
  if completion:sub(1, #last_prefix_line) == last_prefix_line then
    return completion:sub(#last_prefix_line + 1)
  end

  
  local max_overlap = math.min(#prefix, #completion)
  for overlap = max_overlap, 1, -1 do
    if prefix:sub(-overlap) == completion:sub(1, overlap) then
      return completion:sub(overlap + 1)
    end
  end

  return completion
end

local function strip_suffix_overlap(completion, suffix)
  if not completion or completion == "" then
    return ""
  end

  if not suffix or suffix == "" then
    return completion
  end

  local max_overlap = math.min(#completion, #suffix)
  for overlap = max_overlap, 1, -1 do
    if completion:sub(-overlap) == suffix:sub(1, overlap) then
      return completion:sub(1, #completion - overlap)
    end
  end

  return completion
end


describe("strip_prefix_overlap", function()
  it("should handle empty prefix", function()
    local result = strip_prefix_overlap("", "hello world")
    assert_equals(result, "hello world")
  end)
  
  it("should handle single line prefix with full match", function()
    local result = strip_prefix_overlap("    ", "    print('hello')")
    assert_equals(result, "print('hello')")
  end)
  
  it("should handle multiline prefix - last line match", function()
    local prefix = "fn main() {\n    println!(\"Hello\");\n    "
    local completion = "    let x = 5;"
    local result = strip_prefix_overlap(prefix, completion)
    assert_equals(result, "let x = 5;")
  end)
  
  it("should handle twoSum function completion", function()
    local prefix = "fn two_sum(nums: Vec<i32>, target: i32) -> Vec<i32> {\n    "
    local completion = "    let mut map = HashMap::new();\n    for (i, &num) in nums.iter().enumerate() {\n        let complement = target - num;\n        if let Some(&j) = map.get(&complement) {\n            return vec![j as i32, i as i32];\n        }\n        map.insert(num, i);\n    }\n    vec![]"
    local result = strip_prefix_overlap(prefix, completion)
    assert_equals(result:sub(1, 1), "l")
    assert_contains(result, "HashMap")
    assert_contains(result, "complement")
  end)
end)

describe("strip_suffix_overlap", function()
  it("should handle empty suffix", function()
    local result = strip_suffix_overlap("hello world", "")
    assert_equals(result, "hello world")
  end)
  
  it("should strip overlapping suffix", function()
    local result = strip_suffix_overlap("hello world\n}", "\n}")
    assert_equals(result, "hello world")
  end)
end)

describe("Full twoSum integration", function()
  it("should correctly process twoSum completion", function()
    
    local prefix = "fn two_sum(nums: Vec<i32>, target: i32) -> Vec<i32> {\n    "
    local suffix = "\n}"
    local completion = "    let mut map = HashMap::new();\n    for (i, &num) in nums.iter().enumerate() {\n        let complement = target - num;\n        if let Some(&j) = map.get(&complement) {\n            return vec![j as i32, i as i32];\n        }\n        map.insert(num, i);\n    }\n    vec![]"
    
    
    local normalized = strip_prefix_overlap(prefix, completion)
    normalized = strip_suffix_overlap(normalized, suffix)
    
    
    assert_equals(normalized:sub(1, 1), "l")
    assert_contains(normalized, "HashMap::new()")
    assert_contains(normalized, "for (i, &num)")
    assert_contains(normalized, "complement")
    assert_contains(normalized, "map.get(&complement)")
    assert_contains(normalized, "vec![j as i32, i as i32]")
    assert_contains(normalized, "map.insert(num, i)")
    assert_contains(normalized, "vec![]")
    
    
    local lines = {}
    for line in normalized:gmatch("[^\n]+") do
      table.insert(lines, line)
    end
    
    print("\n    Generated twoSum implementation:")
    for i, line in ipairs(lines) do
      print(string.format("    %d. %s", i, line))
    end
    
    assert_equals(lines[1]:sub(1, 3), "let")
    assert_contains(lines[#lines], "vec![]")
  end)
end)

describe("Prefix building logic", function()
  it("should build prefix for first line", function()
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
    
    assert_equals(prefix, "")
  end)
  
  it("should build prefix for second line", function()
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
    
    assert_equals(prefix, "fn main() {\n    ")
  end)
  
  it("should build prefix for twoSum scenario", function()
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
    
    assert_contains(prefix, "fn two_sum")
    assert_contains(prefix, "    ")
    assert_equals(prefix:sub(-4), "    ")
  end)
end)


print("\n" .. string.rep("=", 60))
print(string.format("RESULTS: %d passed, %d failed", passed, failed))
print(string.rep("=", 60))

if failed > 0 then
  os.exit(1)
end