#!/usr/bin/env luajit




local function split_lines(text)
  local lines = {}
  
  if text == "" then
    return lines
  end
  
  
  local start = 1
  while true do
    local pos = text:find("\n", start, true)
    if pos then
      table.insert(lines, text:sub(start, pos - 1))
      start = pos + 1
    else
      
      table.insert(lines, text:sub(start))
      break
    end
  end
  
  return lines
end

local function build_virt_lines(lines)
  local virt_lines = {}
  for i = 2, #lines do
    table.insert(virt_lines, lines[i])
  end
  return virt_lines
end

print("Testing multiline completion display logic")
print(string.rep("=", 60))


print("\nTest 1: Single line completion")
local completion1 = "println!(\"hello\");"
local lines1 = split_lines(completion1)
print("  Input: " .. completion1)
print("  Lines count: " .. #lines1)
print("  First line: " .. lines1[1])
print("  Virt lines count: " .. #build_virt_lines(lines1))
assert(#lines1 == 1, "Should have 1 line")
assert(#build_virt_lines(lines1) == 0, "Should have 0 virt lines")
print("  ✓ PASS")


print("\nTest 2: Two line completion")
local completion2 = "let x = 5;\nlet y = 10;"
local lines2 = split_lines(completion2)
print("  Input: " .. completion2:gsub("\n", "\\n"))
print("  Lines count: " .. #lines2)
print("  Line 1: " .. lines2[1])
print("  Line 2: " .. lines2[2])
local virt2 = build_virt_lines(lines2)
print("  Virt lines count: " .. #virt2)
print("  Virt line 1: " .. virt2[1])
assert(#lines2 == 2, "Should have 2 lines")
assert(#virt2 == 1, "Should have 1 virt line")
assert(virt2[1] == "let y = 10;", "Virt line should be second line")
print("  ✓ PASS")


print("\nTest 3: Full twoSum completion")
local completion3 = "let mut map = HashMap::new();\n" ..
  "    for (i, &num) in nums.iter().enumerate() {\n" ..
  "        let complement = target - num;\n" ..
  "        if let Some(&j) = map.get(&complement) {\n" ..
  "            return vec![j as i32, i as i32];\n" ..
  "        }\n" ..
  "        map.insert(num, i);\n" ..
  "    }\n" ..
  "    vec![]"

local lines3 = split_lines(completion3)
print("  Lines count: " .. #lines3)
print("  First line (inline): " .. lines3[1])
print("\n  Virt lines (below cursor):")
local virt3 = build_virt_lines(lines3)
for i, line in ipairs(virt3) do
  print(string.format("    %d. %s", i, line))
end

assert(#lines3 == 9, "Should have 9 lines")
assert(#virt3 == 8, "Should have 8 virt lines")
assert(lines3[1] == "let mut map = HashMap::new();", "First line should be HashMap init")
assert(virt3[1] == "    for (i, &num) in nums.iter().enumerate() {", "Second line should be for loop")
assert(virt3[#virt3] == "    vec![]", "Last virt line should be vec![]")
print("  ✓ PASS")


print("\nTest 4: Completion with empty lines")
local completion4 = "line1\n\nline3\n\nline5"
local lines4 = split_lines(completion4)
print("  Input: " .. completion4:gsub("\n", "\\n"))
print("  Lines count: " .. #lines4)
for i, line in ipairs(lines4) do
  print(string.format("    %d. %q", i, line))
end
assert(#lines4 == 5, "Should have 5 lines including empty ones")
assert(lines4[2] == "", "Second line should be empty")
assert(lines4[4] == "", "Fourth line should be empty")
print("  ✓ PASS")


print("\nTest 5: Simulating ghost.lua display")
local cursor_row, cursor_col = 1, 4  
local completion5 = "let mut map = HashMap::new();\n" ..
  "    for (i, &num) in nums.iter().enumerate() {\n" ..
  "        let complement = target - num;"

local lines5 = split_lines(completion5)
print("  Cursor position: row " .. cursor_row .. ", col " .. cursor_col)
print("  Inline text (at cursor): " .. lines5[1])
print("  Below cursor:")
for i = 2, #lines5 do
  print("    " .. lines5[i])
end

assert(lines5[1] == "let mut map = HashMap::new();", "Inline text should be first line")
print("  ✓ PASS")

print("\n" .. string.rep("=", 60))
print("All display tests passed!")
print(string.rep("=", 60))