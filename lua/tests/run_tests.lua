






local M = {}


local total_passed = 0
local total_failed = 0
local test_files = {
  "config_test",
  "client_test", 
  "ghost_test",
  "trigger_test",
  "init_test",
  "utils_test_new",
}

function M.run_all_tests()
  print("\n" .. string.rep("#", 70))
  print("#" .. string.rep(" ", 20) .. "NSUG COMPLETE TEST SUITE" .. string.rep(" ", 21) .. "#")
  print("#" .. string.rep(" ", 68) .. "#")
  print("#" .. string.rep(" ", 10) .. "Testing all nvim plugin modules" .. string.rep(" ", 27) .. "#")
  print(string.rep("#", 70))
  
  local all_passed = true
  
  for _, test_file in ipairs(test_files) do
    print("\n" .. string.rep("-", 70))
    print("Running: " .. test_file .. ".lua")
    print(string.rep("-", 70))
    
    
    local ok, test_module = pcall(require, "lua.tests." .. test_file)
    
    if not ok then
      print("  ✗ Failed to load test module: " .. tostring(test_module))
      total_failed = total_failed + 1
      all_passed = false
    else
      
      local module_ok, module_result = pcall(function()
        if test_module.run_all then
          return test_module.run_all()
        else
          
          return true
        end
      end)
      
      if not module_ok then
        print("  ✗ Test execution failed: " .. tostring(module_result))
        total_failed = total_failed + 1
        all_passed = false
      elseif module_result == false then
        all_passed = false
      end
    end
  end
  
  
  print("\n" .. string.rep("=", 70))
  print("=" .. string.rep(" ", 20) .. "FINAL SUMMARY" .. string.rep(" ", 35) .. "=")
  print(string.rep("=", 70))
  print(string.format("  Total test files: %d", #test_files))
  print(string.format("  Overall result: %s", all_passed and "✓ ALL PASSED" or "✗ SOME FAILED"))
  print(string.rep("=", 70))
  
  return all_passed
end


if arg and arg[0] and arg[0]:match("run_tests%.lua$") then
  local success = M.run_all_tests()
  vim.cmd("qa! " .. (success and 0 or 1))
end

return M
