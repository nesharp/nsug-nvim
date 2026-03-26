

local M = {}


M.config = {
  
  server_url = "http://127.0.0.1:9123",
  
  
  output_dir = vim.fn.stdpath("data") .. "/nsug_test_reports",
  
  
  use_real_llm = true,
  
  
  timeout_ms = 10000,
}


M.results = {}
M.current_test = nil


local function log(msg, level)
  level = level or vim.log.levels.INFO
  vim.notify("[NSUG Test] " .. msg, level)
end

local function ensure_dir(dir)
  vim.fn.mkdir(dir, "p")
end

local function escape_json(str)
  return str:gsub('\\', '\\\\')
            :gsub('"', '\\"')
            :gsub('\n', '\\n')
            :gsub('\r', '\\r')
            :gsub('\t', '\\t')
end

local function make_request(params, callback)
  local body = vim.fn.json_encode(params)
  local stdout_chunks = {}
  local stderr_chunks = {}
  
  local job_id = vim.fn.jobstart({
    "curl", "-s", "-X", "POST",
    "--max-time", tostring(math.floor(M.config.timeout_ms / 1000)),
    M.config.server_url .. "/complete",
    "-H", "Content-Type: application/json",
    "-d", body,
  }, {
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
        callback(nil, "JSON parse failed: " .. result)
        return
      end
      
      callback(decoded, nil)
    end,
  })
  
  if job_id <= 0 then
    callback(nil, "Failed to start curl job")
  end
end


M.scenarios = {}


local function scenario(name, description, filetype, setup_fn)
  M.scenarios[name] = {
    name = name,
    description = description,
    filetype = filetype,
    setup = setup_fn,
  }
end






scenario("partial_identifier", 
  "Typing partial identifier should complete the full expression",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 1,
      cursor_col = 5,
      prefix = "conso",
      suffix = "",
      context = [[
function calculateSum(a: number, b: number): number {
  return a + b;
}

// Main execution
const result = calculateSum(10, 20);
]],
    }
  end
)


scenario("mid_line_completion",
  "Completion in the middle of a line with existing code after cursor",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 3,
      cursor_col = 10,
      prefix = "const result = ",
      suffix = "(10, 20);",
      context = [[
function calculateSum(a: number, b: number): number {
  return a + b;
}

const result = (10, 20);
]],
    }
  end
)


scenario("function_body_start",
  "Completing function body after typing opening brace",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 1,
      cursor_col = 24,
      prefix = "function processData() {",
      suffix = "\n}",
      context = [[
interface DataItem {
  id: number;
  name: string;
  value: number;
}

function processData() {
}
]],
    }
  end
)


scenario("object_property",
  "Completing object property access",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 6,
      cursor_col = 10,
      prefix = "console.",
      suffix = "",
      context = [[
const user = {
  name: "John",
  age: 30,
  email: "john@example.com"
};

console.
]],
    }
  end
)


scenario("method_call_arguments",
  "Completing method call with arguments",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 5,
      cursor_col = 12,
      prefix = "items.map(",
      suffix = ")",
      context = [[
const items = [1, 2, 3, 4, 5];

// Transform items
items.map()
]],
    }
  end
)


scenario("import_statement",
  "Completing import statement",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 1,
      cursor_col = 17,
      prefix = "import { ",
      suffix = " } from './utils';",
      context = [[
import { } from './utils';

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
      cursor_line = 4,
      cursor_col = 5,
      prefix = "if (",
      suffix = ") {\n  \n}",
      context = [[
const value = 42;
const threshold = 50;

if () {
  
}
]],
    }
  end
)


scenario("return_statement",
  "Completing return statement",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 3,
      cursor_col = 10,
      prefix = "  return ",
      suffix = ";\n}",
      context = [[
function getUserName(user: { firstName: string; lastName: string }) {
  const fullName = `${user.firstName} ${user.lastName}`;
  return ;
}
]],
    }
  end
)


scenario("array_method_chain",
  "Completing array method chain",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 3,
      cursor_col = 20,
      prefix = "const result = data.filter(x => x > 0).",
      suffix = ";",
      context = [[
const data = [1, -2, 3, -4, 5, -6];

const result = data.filter(x => x > 0).;
]],
    }
  end
)


scenario("class_method",
  "Completing class method implementation",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 4,
      cursor_col = 19,
      prefix = "  calculateArea() {",
      suffix = "\n  }",
      context = [[
class Rectangle {
  constructor(private width: number, private height: number) {}
  
  calculateArea() {
  }
}
]],
    }
  end
)


scenario("arrow_function_body",
  "Completing arrow function body",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 2,
      cursor_col = 28,
      prefix = "const double = (x: number) => ",
      suffix = ";",
      context = [[
// Math utilities
const double = (x: number) => ;
]],
    }
  end
)


scenario("try_catch",
  "Completing try-catch block",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 2,
      cursor_col = 6,
      prefix = "try {\n      ",
      suffix = "\n    }",
      context = [[
async function fetchData() {
  try {
      
    }
}
]],
    }
  end
)


scenario("event_handler",
  "Completing event handler",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 3,
      cursor_col = 32,
      prefix = "button.addEventListener('click', ",
      suffix = ");",
      context = [[
const button = document.getElementById('submit');

button.addEventListener('click', );
]],
    }
  end
)


scenario("generic_type",
  "Completing generic type usage",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 5,
      cursor_col = 21,
      prefix = "const items: Array<",
      suffix = "> = [];",
      context = [[
interface User {
  id: number;
  name: string;
}

const items: Array<> = [];
]],
    }
  end
)


scenario("destructuring",
  "Completing destructuring pattern",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 6,
      cursor_col = 10,
      prefix = "const { ",
      suffix = " } = user;",
      context = [[
const user = {
  id: 1,
  name: "John",
  email: "john@example.com",
  age: 30
};

const { } = user;
]],
    }
  end
)


scenario("comment_continuation",
  "Completing JSDoc comment",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 2,
      cursor_col = 7,
      prefix = "/**\n * ",
      suffix = "\n */",
      context = [[
/**
 * 
 */
function processData(data: string): string {
  return data.toUpperCase();
}
]],
    }
  end
)


scenario("string_interpolation",
  "Completing template literal interpolation",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 3,
      cursor_col = 21,
      prefix = 'const message = `Hello, ',
      suffix = '`;',
      context = [[
const userName = "Alice";
const age = 25;

const message = `Hello, `;
]],
    }
  end
)


scenario("conditional_operator",
  "Completing ternary conditional",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 3,
      cursor_col = 16,
      prefix = "const status = isActive ? ",
      suffix = " : '';",
      context = [[
const isActive = true;
const userName = "John";

const status = isActive ?  : '';
]],
    }
  end
)


scenario("async_await",
  "Completing async function with await",
  "typescript",
  function()
    return {
      filepath = "/test/file.ts",
      cursor_line = 2,
      cursor_col = 2,
      prefix = "async function loadData() {\n  ",
      suffix = "\n}",
      context = [[
// API client
async function loadData() {
  
}
]],
    }
  end
)


scenario("express_route",
  "Completing Express.js route handler",
  "typescript",
  function()
    return {
      filepath = "/test/server.ts",
      cursor_line = 5,
      cursor_col = 24,
      prefix = "app.get('/users', ",
      suffix = ");",
      context = [[
import express from 'express';
const app = express();

// Get all users
app.get('/users', );

app.listen(3000);
]],
    }
  end
)


scenario("react_component",
  "Completing React component body",
  "typescript",
  function()
    return {
      filepath = "/test/component.tsx",
      cursor_line = 4,
      cursor_col = 23,
      prefix = "export function Button({ label }: ButtonProps) {",
      suffix = "\n}",
      context = [[
interface ButtonProps {
  label: string;
  onClick?: () => void;
}

export function Button({ label }: ButtonProps) {
}
]],
    }
  end
)


scenario("sql_query",
  "Completing SQL query builder chain",
  "typescript",
  function()
    return {
      filepath = "/test/db.ts",
      cursor_line = 5,
      cursor_col = 25,
      prefix = "const users = await db.select('*').from('users').",
      suffix = ";",
      context = [[
import { db } from './database';

async function getActiveUsers() {
  const users = await db.select('*').from('users').;
  return users;
}
]],
    }
  end
)


scenario("graphql_query",
  "Completing GraphQL query",
  "typescript",
  function()
    return {
      filepath = "/test/api.ts",
      cursor_line = 2,
      cursor_col = 24,
      prefix = "const query = `\n  query GetUser($id: ID!) {\n    ",
      suffix = "\n  }\n`;",
      context = [[
// GraphQL queries
const query = `
  query GetUser($id: ID!) {
    
  }
`;
]],
    }
  end
)


scenario("test_assertion",
  "Completing test assertion",
  "typescript",
  function()
    return {
      filepath = "/test/test.ts",
      cursor_line = 5,
      cursor_col = 2,
      prefix = "  it('should calculate sum', () => {\n    ",
      suffix = "\n  });",
      context = [[
import { describe, it, expect } from '@jest/globals';
import { sum } from './math';

describe('math', () => {
  it('should calculate sum', () => {
    
  });
});
]],
    }
  end
)


scenario("config_object",
  "Completing configuration object",
  "typescript",
  function()
    return {
      filepath = "/test/config.ts",
      cursor_line = 2,
      cursor_col = 21,
      prefix = "const config: Config = {",
      suffix = "\n};",
      context = [[
interface Config {
  port: number;
  host: string;
  debug: boolean;
}

const config: Config = {
};
]],
    }
  end
)


function M.run_scenario(name, callback)
  local scenario = M.scenarios[name]
  if not scenario then
    log("Unknown scenario: " .. name, vim.log.levels.ERROR)
    if callback then callback(nil, "Unknown scenario") end
    return
  end
  
  M.current_test = name
  log("Running scenario: " .. name)
  
  local test_data = scenario.setup()
  local params = {
    filepath = test_data.filepath,
    cursor_line = test_data.cursor_line,
    cursor_col = test_data.cursor_col,
    prefix = test_data.prefix,
    suffix = test_data.suffix,
  }
  
  
  if test_data.context then
    params.prefix = test_data.context .. params.prefix
    params.cursor_line = params.cursor_line + select(2, test_data.context:gsub("\n", "\n"))
  end
  
  local start_time = vim.loop.hrtime()
  
  make_request(params, function(response, error)
    local end_time = vim.loop.hrtime()
    local duration_ms = (end_time - start_time) / 1000000
    
    local result = {
      name = name,
      description = scenario.description,
      filetype = scenario.filetype,
      params = params,
      response = response,
      error = error,
      duration_ms = duration_ms,
      timestamp = os.time(),
    }
    
    table.insert(M.results, result)
    
    if error then
      log("Scenario '" .. name .. "' failed: " .. error, vim.log.levels.ERROR)
    else
      log("Scenario '" .. name .. "' completed in " .. string.format("%.2f", duration_ms) .. "ms")
    end
    
    if callback then callback(result, error) end
  end)
end


function M.generate_report()
  ensure_dir(M.config.output_dir)
  
  local timestamp = os.date("%Y%m%d_%H%M%S")
  local report_file = M.config.output_dir .. "/completion_test_report_" .. timestamp .. ".md"
  
  local lines = {
    "# NSUG Completion Test Report",
    "",
    "**Generated:** " .. os.date("%Y-%m-%d %H:%M:%S"),
    "**Total Scenarios:** " .. #M.results,
    "**Server URL:** " .. M.config.server_url,
    "",
    "---",
    "",
  }
  
  
  local passed = 0
  local failed = 0
  for _, result in ipairs(M.results) do
    if result.error then
      failed = failed + 1
    else
      passed = passed + 1
    end
  end
  
  table.insert(lines, "## Summary")
  table.insert(lines, "")
  table.insert(lines, "- **Passed:** " .. passed)
  table.insert(lines, "- **Failed:** " .. failed)
  table.insert(lines, "- **Success Rate:** " .. string.format("%.1f", (passed / #M.results) * 100) .. "%")
  table.insert(lines, "")
  table.insert(lines, "---")
  table.insert(lines, "")
  
  
  for i, result in ipairs(M.results) do
    table.insert(lines, "## Test " .. i .. ": " .. result.name)
    table.insert(lines, "")
    table.insert(lines, "**Description:** " .. result.description)
    table.insert(lines, "")
    table.insert(lines, "**Filetype:** " .. result.filetype)
    table.insert(lines, "")
    table.insert(lines, "**Duration:** " .. string.format("%.2f", result.duration_ms) .. "ms")
    table.insert(lines, "")
    
    if result.error then
      table.insert(lines, "**Status:** FAILED")
      table.insert(lines, "")
      table.insert(lines, "**Error:** " .. result.error)
    else
      table.insert(lines, "**Status:** PASSED")
      table.insert(lines, "")
      
      
      table.insert(lines, "### Input Context")
      table.insert(lines, "")
      table.insert(lines, "```typescript")
      table.insert(lines, "-- Prefix (last 100 chars):")
      local prefix_preview = result.params.prefix
      if #prefix_preview > 100 then
        prefix_preview = "..." .. prefix_preview:sub(-100)
      end
      table.insert(lines, prefix_preview)
      table.insert(lines, "")
      table.insert(lines, "-- Suffix (first 100 chars):")
      local suffix_preview = result.params.suffix
      if #suffix_preview > 100 then
        suffix_preview = suffix_preview:sub(1, 100) .. "..."
      end
      table.insert(lines, suffix_preview)
      table.insert(lines, "```")
      table.insert(lines, "")
      
      
      table.insert(lines, "### Completion Result")
      table.insert(lines, "")
      if result.response and result.response.completion then
        table.insert(lines, "```")
        table.insert(lines, result.response.completion)
        table.insert(lines, "```")
        table.insert(lines, "")
        
        
        table.insert(lines, "### Validation Notes")
        table.insert(lines, "")
        table.insert(lines, "- [ ] Completion is syntactically correct")
        table.insert(lines, "- [ ] Completion fits naturally between prefix and suffix")
        table.insert(lines, "- [ ] No duplicate code from prefix/suffix")
        table.insert(lines, "- [ ] Proper indentation")
        table.insert(lines, "- [ ] Contextually relevant")
        table.insert(lines, "")
        
        
        table.insert(lines, "**Issues Found:**")
        table.insert(lines, "")
        table.insert(lines, "_Add any issues observed during manual review_")
        table.insert(lines, "")
      else
        table.insert(lines, "*No completion returned*")
        table.insert(lines, "")
      end
      
      
      if result.response and result.response.context_used and #result.response.context_used > 0 then
        table.insert(lines, "### Context Retrieved")
        table.insert(lines, "")
        table.insert(lines, "**Chunks used:** " .. #result.response.context_used)
        table.insert(lines, "")
        for j, chunk in ipairs(result.response.context_used) do
          table.insert(lines, "**Chunk " .. j .. ":** " .. chunk.file_path .. ":" .. chunk.start_line .. "-" .. chunk.end_line)
          table.insert(lines, "```")
          table.insert(lines, chunk.content:sub(1, 200))
          if #chunk.content > 200 then
            table.insert(lines, "...")
          end
          table.insert(lines, "```")
          table.insert(lines, "")
        end
      end
    end
    
    table.insert(lines, "---")
    table.insert(lines, "")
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
  local scenario_names = vim.tbl_keys(M.scenarios)
  table.sort(scenario_names)
  
  log("Starting completion test suite with " .. #scenario_names .. " scenarios...")
  log("Server URL: " .. M.config.server_url)
  
  local index = 1
  
  local function run_next()
    if index > #scenario_names then
      log("All scenarios completed!")
      local report_file = M.generate_report()
      if report_file then
        log("Opening report...")
        vim.cmd("edit " .. report_file)
      end
      return
    end
    
    local name = scenario_names[index]
    index = index + 1
    
    run_next()
  end
  
  
  run_next()
end


function M.run_test(name)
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


function M.list_scenarios()
  log("Available test scenarios:")
  local names = vim.tbl_keys(M.scenarios)
  table.sort(names)
  for _, name in ipairs(names) do
    local scenario = M.scenarios[name]
    print("  - " .. name .. ": " .. scenario.description)
  end
end

return M
