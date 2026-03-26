

local M = {}


M.config = {
  server_url = "http://127.0.0.1:9123",
  output_dir = vim.fn.stdpath("data") .. "/nsug_test_reports",
  timeout_ms = 15000,
}


M.results = {}


local function log(msg, level)
  level = level or vim.log.levels.INFO
  vim.notify("[NSUG Test] " .. msg, level)
end

local function ensure_dir(dir)
  vim.fn.mkdir(dir, "p")
end


local function make_request(params, callback)
  local body = vim.fn.json_encode(params)
  local stdout_chunks = {}
  local stderr_chunks = {}
  
  local cmd = {
    "curl", "-s", "-X", "POST",
    "--max-time", tostring(math.floor(M.config.timeout_ms / 1000)),
    M.config.server_url .. "/complete",
    "-H", "Content-Type: application/json",
    "-d", body,
  }
  
  local job_id = vim.fn.jobstart(cmd, {
    stdout_buffered = true,
    on_stdout = function(_, data)
      if data then
        for _, chunk in ipairs(data) do
          if chunk and chunk ~= "" then
            table.insert(stdout_chunks, chunk)
          end
        end
      end
    end,
    on_stderr = function(_, data)
      if data then
        for _, chunk in ipairs(data) do
          if chunk and chunk ~= "" then
            table.insert(stderr_chunks, chunk)
          end
        end
      end
    end,
    on_exit = function(_, exit_code)
      if exit_code ~= 0 then
        local stderr = table.concat(stderr_chunks, "\n")
        callback(nil, "Request failed: exit_code=" .. exit_code .. ", stderr=" .. stderr)
        return
      end
      
      local result = table.concat(stdout_chunks, "")
      if result == "" then
        callback(nil, "Empty response")
        return
      end
      
      local ok, decoded = pcall(vim.fn.json_decode, result)
      if not ok or not decoded then
        callback(nil, "JSON parse failed: " .. tostring(result):sub(1, 200))
        return
      end
      
      callback(decoded, nil)
    end,
  })
  
  if job_id <= 0 then
    callback(nil, "Failed to start curl job")
  end
end





local scenarios = {}

local function scenario(name, description, filetype, setup_fn)
  scenarios[name] = {
    name = name,
    description = description,
    filetype = filetype,
    setup = setup_fn,
  }
end


scenario("partial_identifier", 
  "Typing partial identifier 'conso' should complete appropriately",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 8,
      cursor_col = 5,
      prefix = "function calculateSum(a: number, b: number): number {\n  return a + b;\n}\n\n// Main execution\nconst result = calculateSum(10, 20);\n\nconso",
      suffix = "",
    }
  end
)


scenario("mid_line_completion",
  "Completion in the middle of a line with existing code after cursor",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 4,
      cursor_col = 15,
      prefix = "function calculateSum(a: number, b: number): number {\n  return a + b;\n}\n\nconst result = ",
      suffix = "(10, 20);",
    }
  end
)


scenario("function_body_start",
  "Completing function body after typing opening brace",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 6,
      cursor_col = 24,
      prefix = "interface DataItem {\n  id: number;\n  name: string;\n  value: number;\n}\n\nfunction processData() {",
      suffix = "\n}",
    }
  end
)


scenario("object_property",
  "Completing object property access after 'console.'",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 7,
      cursor_col = 10,
      prefix = "const user = {\n  name: \"John\",\n  age: 30,\n  email: \"john@example.com\"\n};\n\nconsole.",
      suffix = "",
    }
  end
)


scenario("method_call_arguments",
  "Completing method call with arguments inside map()",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 4,
      cursor_col = 12,
      prefix = "const items = [1, 2, 3, 4, 5];\n\n// Transform items\nconst doubled = items.map(",
      suffix = ");",
    }
  end
)


scenario("import_statement",
  "Completing import statement with named imports",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 1,
      cursor_col = 10,
      prefix = "import { ",
      suffix = " } from './utils';",
      context_after = [[

export function main() {
  return helper();
}
]],
    }
  end
)


scenario("if_condition",
  "Completing if statement condition",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 5,
      cursor_col = 5,
      prefix = "const value = 42;\nconst threshold = 50;\n\nif (",
      suffix = ") {\n  \n}",
    }
  end
)


scenario("return_statement",
  "Completing return statement with expression",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 4,
      cursor_col = 10,
      prefix = "function getUserName(user: { firstName: string; lastName: string }) {\n  const fullName = `${user.firstName} ${user.lastName}`;\n  return ",
      suffix = ";\n}",
    }
  end
)


scenario("array_method_chain",
  "Completing array method chain after filter()",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 4,
      cursor_col = 42,
      prefix = "const data = [1, -2, 3, -4, 5, -6];\n\n// Transform data\nconst result = data.filter(x => x > 0).",
      suffix = ";",
    }
  end
)


scenario("class_method",
  "Completing class method implementation",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 5,
      cursor_col = 21,
      prefix = "class Rectangle {\n  constructor(private width: number, private height: number) {}\n  \n  calculateArea() {",
      suffix = "\n  }\n}",
    }
  end
)


scenario("arrow_function_body",
  "Completing arrow function body",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 3,
      cursor_col = 30,
      prefix = "// Math utilities\nconst double = (x: number) => ",
      suffix = ";",
    }
  end
)


scenario("try_catch",
  "Completing try-catch block with await",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 3,
      cursor_col = 6,
      prefix = "async function fetchData() {\n  try {\n      ",
      suffix = "\n    }\n}",
    }
  end
)


scenario("event_handler",
  "Completing event handler callback",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 4,
      cursor_col = 34,
      prefix = "const button = document.getElementById('submit');\nconst message = 'Clicked!';\n\nbutton.addEventListener('click', ",
      suffix = ");",
    }
  end
)


scenario("generic_type",
  "Completing generic type parameter",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 7,
      cursor_col = 21,
      prefix = "interface User {\n  id: number;\n  name: string;\n}\n\nconst items: Array<",
      suffix = "> = [];",
    }
  end
)


scenario("destructuring",
  "Completing destructuring pattern from object",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 8,
      cursor_col = 10,
      prefix = "const user = {\n  id: 1,\n  name: \"John\",\n  email: \"john@example.com\",\n  age: 30\n};\n\nconst { ",
      suffix = " } = user;",
    }
  end
)


scenario("jsdoc_comment",
  "Completing JSDoc comment",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 2,
      cursor_col = 7,
      prefix = "/**\n * ",
      suffix = "\n */",
      context_after = [[
function processData(data: string): string {
  return data.toUpperCase();
}
]],
    }
  end
)


scenario("template_literal",
  "Completing template literal interpolation",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 4,
      cursor_col = 23,
      prefix = "const userName = \"Alice\";\nconst age = 25;\n\nconst message = `Hello, ",
      suffix = "`;",
    }
  end
)


scenario("ternary_operator",
  "Completing ternary conditional operator",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 4,
      cursor_col = 18,
      prefix = "const isActive = true;\nconst userName = \"John\";\n\nconst status = isActive ? ",
      suffix = " : 'inactive';",
    }
  end
)


scenario("async_await",
  "Completing async function with await",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 3,
      cursor_col = 2,
      prefix = "// API client\nasync function loadData() {\n  ",
      suffix = "\n}",
    }
  end
)


scenario("express_route",
  "Completing Express.js route handler",
  "typescript",
  function()
    return {
      filepath = "/test/server.ts",
      cursor_line = 6,
      cursor_col = 24,
      prefix = "import express from 'express';\nconst app = express();\n\n// Get all users\napp.get('/users', ",
      suffix = ");\n\napp.listen(3000);",
    }
  end
)


scenario("react_component",
  "Completing React component body",
  "typescript",
  function()
    return {
      filepath = "/test/component.tsx",
      cursor_line = 5,
      cursor_col = 43,
      prefix = "interface ButtonProps {\n  label: string;\n  onClick?: () => void;\n}\n\nexport function Button({ label }: ButtonProps) {",
      suffix = "\n}",
    }
  end
)


scenario("sql_builder",
  "Completing SQL query builder chain",
  "typescript",
  function()
    return {
      filepath = "/test/db.ts",
      cursor_line = 5,
      cursor_col = 47,
      prefix = "import { db } from './database';\n\nasync function getActiveUsers() {\n  const users = await db.select('*').from('users').",
      suffix = ";\n  return users;\n}",
    }
  end
)


scenario("graphql_query",
  "Completing GraphQL query",
  "typescript",
  function()
    return {
      filepath = "/test/api.ts",
      cursor_line = 3,
      cursor_col = 26,
      prefix = "// GraphQL queries\nconst query = `\n  query GetUser($id: ID!) {\n    ",
      suffix = "\n  }\n`;",
    }
  end
)


scenario("test_assertion",
  "Completing test assertion with expect",
  "typescript",
  function()
    return {
      filepath = "/test/test.ts",
      cursor_line = 6,
      cursor_col = 4,
      prefix = "import { describe, it, expect } from '@jest/globals';\nimport { sum } from './math';\n\ndescribe('math', () => {\n  it('should calculate sum', () => {\n    ",
      suffix = "\n  });\n});",
    }
  end
)


scenario("config_object",
  "Completing configuration object properties",
  "typescript",
  function()
    return {
      filepath = "/test/config.ts",
      cursor_line = 6,
      cursor_col = 23,
      prefix = "interface Config {\n  port: number;\n  host: string;\n  debug: boolean;\n}\n\nconst config: Config = {",
      suffix = "\n};",
    }
  end
)


scenario("stale_completion",
  "Testing that 'conso' doesn't suggest stale 'sole.log' after user types more",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 2,
      cursor_col = 5,
      prefix = "// Test stale completion\nconso",
      suffix = "",
    }
  end
)


scenario("multiline_completion",
  "Testing multi-line completion in function",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 2,
      cursor_col = 18,
      prefix = "function init() {\n  ",
      suffix = "\n}",
    }
  end
)


scenario("inside_string",
  "Testing completion inside a string literal",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 2,
      cursor_col = 21,
      prefix = "const apiUrl = \"https://api.example.com/",
      suffix = "\";",
    }
  end
)


scenario("chain_completion",
  "Testing completion in long method chain",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 3,
      cursor_col = 60,
      prefix = "const data = [1, 2, 3, 4, 5];\n\nconst result = data.filter(x => x > 2).map(x => x * 2).",
      suffix = ";",
    }
  end
)


scenario("variable_declaration",
  "Testing variable declaration completion",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 2,
      cursor_col = 6,
      prefix = "const items = [1, 2, 3];\nconst ",
      suffix = ";",
    }
  end
)


function M.run_scenario(name, callback)
  local scenario_def = scenarios[name]
  if not scenario_def then
    log("Unknown scenario: " .. name, vim.log.levels.ERROR)
    if callback then callback(nil, "Unknown scenario") end
    return
  end
  
  log("Running scenario: " .. name)
  
  local test_data = scenario_def.setup()
  local params = {
    filepath = test_data.filepath,
    cursor_line = test_data.cursor_line,
    cursor_col = test_data.cursor_col,
    prefix = test_data.prefix,
    suffix = test_data.suffix,
  }
  
  local start_time = vim.loop.hrtime()
  
  make_request(params, function(response, error)
    local end_time = vim.loop.hrtime()
    local duration_ms = (end_time - start_time) / 1000000
    
    local result = {
      name = name,
      description = scenario_def.description,
      filetype = scenario_def.filetype,
      params = params,
      response = response,
      error = error,
      duration_ms = duration_ms,
      timestamp = os.time(),
    }
    
    table.insert(M.results, result)
    
    if error then
      log("Scenario '" .. name .. "' FAILED: " .. error, vim.log.levels.ERROR)
    else
      local completion_preview = ""
      if response and response.completion then
        completion_preview = response.completion:gsub("\n", "\\n"):sub(1, 60)
        if #response.completion > 60 then
          completion_preview = completion_preview .. "..."
        end
      end
      log("Scenario '" .. name .. "' OK (" .. string.format("%.1f", duration_ms) .. "ms): " .. completion_preview)
    end
    
    if callback then callback(result, error) end
  end)
end


function M.generate_report()
  ensure_dir(M.config.output_dir)
  
  local timestamp = os.date("%Y%m%d_%H%M%S")
  local report_file = M.config.output_dir .. "/completion_test_report_" .. timestamp .. ".md"
  
  local lines = {}
  
  local function add(line)
    table.insert(lines, line or "")
  end
  
  
  add("# NSUG Completion Test Report")
  add("")
  add("**Generated:** " .. os.date("%Y-%m-%d %H:%M:%S"))
  add("**Total Scenarios:** " .. #M.results)
  add("**Server URL:** " .. M.config.server_url)
  add("")
  add("---")
  add("")
  
  
  local passed = 0
  local failed = 0
  local total_duration = 0
  
  for _, result in ipairs(M.results) do
    if result.error then
      failed = failed + 1
    else
      passed = passed + 1
    end
    total_duration = total_duration + result.duration_ms
  end
  
  add("## Summary")
  add("")
  add("- **Passed:** " .. passed)
  add("- **Failed:** " .. failed)
  add("- **Success Rate:** " .. string.format("%.1f", (passed / #M.results) * 100) .. "%")
  add("- **Average Duration:** " .. string.format("%.1f", total_duration / #M.results) .. "ms")
  add("")
  add("---")
  add("")
  
  
  for i, result in ipairs(M.results) do
    add("## Test " .. i .. ": " .. result.name)
    add("")
    add("**Description:** " .. result.description)
    add("")
    add("**Filetype:** " .. result.filetype)
    add("")
    add("**Duration:** " .. string.format("%.2f", result.duration_ms) .. "ms")
    add("")
    
    if result.error then
      add("**Status:** FAILED")
      add("")
      add("**Error:** " .. result.error)
    else
      add("**Status:** PASSED")
      add("")
      
      
      add("### Input Context")
      add("")
      add("```typescript")
      add("-- Prefix (last 150 chars):")
      local prefix_preview = result.params.prefix
      if #prefix_preview > 150 then
        prefix_preview = "..." .. prefix_preview:sub(-150)
      end
      add(prefix_preview)
      add("")
      add("-- Suffix (first 150 chars):")
      local suffix_preview = result.params.suffix
      if #suffix_preview > 150 then
        suffix_preview = suffix_preview:sub(1, 150) .. "..."
      end
      add(suffix_preview)
      add("```")
      add("")
      
      
      add("### Completion Result")
      add("")
      if result.response and result.response.completion then
        add("```")
        add(result.response.completion)
        add("```")
        add("")
        
        
        add("### Validation Checklist")
        add("")
        add("- [ ] **No prefix overlap:** Completion doesn't repeat text from prefix")
        add("- [ ] **No suffix overlap:** Completion doesn't repeat text from suffix")
        add("- [ ] **Syntactically valid:** The completed code would be valid " .. result.filetype)
        add("- [ ] **Contextually relevant:** Completion makes sense given the context")
        add("- [ ] **Proper indentation:** Multi-line completions have correct indentation")
        add("- [ ] **No markdown:** Response doesn't contain markdown code fences")
        add("")
        
        
        add("### Auto-Detected Issues")
        add("")
        local issues = {}
        local completion = result.response.completion
        local prefix = result.params.prefix
        local suffix = result.params.suffix
        
        
        if #prefix > 0 and #completion > 0 then
          local max_overlap = math.min(#prefix, #completion)
          for overlap = max_overlap, 1, -1 do
            if prefix:sub(-overlap) == completion:sub(1, overlap) then
              table.insert(issues, "- **PREFIX OVERLAP:** Completion starts with '" .. completion:sub(1, overlap) .. "' which is already in the prefix")
              break
            end
          end
        end
        
        
        if #suffix > 0 and #completion > 0 then
          local max_overlap = math.min(#completion, #suffix)
          for overlap = max_overlap, 1, -1 do
            if completion:sub(-overlap) == suffix:sub(1, overlap) then
              table.insert(issues, "- **SUFFIX OVERLAP:** Completion ends with '" .. completion:sub(-overlap) .. "' which is already in the suffix")
              break
            end
          end
        end
        
        
        if completion:match("^```") or completion:match("```$") then
          table.insert(issues, "- **MARKDOWN FENCES:** Completion contains markdown code fences")
        end
        
        
        if completion:find(result.params.prefix:sub(-50), 1, true) then
          table.insert(issues, "- **ECHO DETECTED:** Completion appears to echo the prefix (possible model issue)")
        end
        
        if #issues == 0 then
          add("*No auto-detected issues*")
        else
          for _, issue in ipairs(issues) do
            add(issue)
          end
        end
        add("")
        
        
        add("### Manual Review Notes")
        add("")
        add("_Add your observations here after reviewing the completion..._")
        add("")
        
      else
        add("*No completion returned*")
        add("")
      end
      
      
      if result.response and result.response.context_used and #result.response.context_used > 0 then
        add("### Context Retrieved")
        add("")
        add("**Chunks used:** " .. #result.response.context_used)
        add("")
        for j, chunk in ipairs(result.response.context_used) do
          add("**Chunk " .. j .. ":** " .. chunk.file_path .. ":" .. chunk.start_line .. "-" .. chunk.end_line)
          add("```")
          local content = chunk.content or ""
          if #content > 300 then
            add(content:sub(1, 300) .. "...")
          else
            add(content)
          end
          add("```")
          add("")
        end
      end
    end
    
    add("---")
    add("")
  end
  
  
  local file = io.open(report_file, "w")
  if file then
    file:write(table.concat(lines, "\n"))
    file:close()
    log("Report saved to: " .. report_file)
    return report_file
  else
    log("Failed to write report to: " .. report_file, vim.log.levels.ERROR)
    return nil
  end
end


function M.run_all()
  M.results = {}
  local scenario_names = vim.tbl_keys(scenarios)
  table.sort(scenario_names)
  
  log("=" .. string.rep("=", 60))
  log("NSUG Completion Test Suite")
  log("=" .. string.rep("=", 60))
  log("Total scenarios: " .. #scenario_names)
  log("Server URL: " .. M.config.server_url)
  log("")
  
  local index = 1
  
  local function run_next()
    if index > #scenario_names then
      log("")
      log("=" .. string.rep("=", 60))
      log("All scenarios completed!")
      log("=" .. string.rep("=", 60))
      local report_file = M.generate_report()
      if report_file then
        log("")
        log("Opening report for review...")
        vim.defer_fn(function()
          vim.cmd("edit " .. report_file)
        end, 100)
      end
      return
    end
    
    local name = scenario_names[index]
    index = index + 1
    
    M.run_scenario(name, function()
      
      vim.defer_fn(run_next, 100)
    end)
  end
  
  
  local health_cmd = {
    "curl", "-s", "--max-time", "2",
    M.config.server_url .. "/health"
  }
  
  vim.fn.jobstart(health_cmd, {
    stdout_buffered = true,
    on_exit = function(_, exit_code)
      if exit_code ~= 0 then
        log("ERROR: Server not responding at " .. M.config.server_url, vim.log.levels.ERROR)
        log("Please start the server first:", vim.log.levels.ERROR)
        log("  cd ../nsug-server && cargo run", vim.log.levels.ERROR)
        return
      end
      
      log("Server is healthy, starting tests...")
      log("")
      run_next()
    end,
  })
end


function M.run_single(name)
  M.results = {}
  M.run_scenario(name, function(result, error)
    if result then
      local report_file = M.generate_report()
      if report_file then
        vim.cmd("edit " .. report_file)
      end
    end
  end)
end


function M.list()
  log("Available test scenarios:")
  log("")
  local names = vim.tbl_keys(scenarios)
  table.sort(names)
  for i, name in ipairs(names) do
    local s = scenarios[name]
    print(string.format("  %2d. %-25s - %s", i, name, s.description))
  end
  log("")
  log("Run a specific test: lua require('test.completion_framework').run_single('" .. names[1] .. "')")
  log("Run all tests:       lua require('test.completion_framework').run_all()")
end

return M
