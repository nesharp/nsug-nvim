


local function test()
  print("=== NSUG Plugin Test ===")
  
  
  local ok, nsug = pcall(require, 'nsug')
  if not ok then
    print("ERROR: Failed to load nsug plugin")
    return
  end
  print("✓ Plugin loaded")
  
  
  local config = require('nsug.config')
  print("✓ Config loaded")
  print("  - min_chars:", config.options.trigger.min_chars)
  print("  - debounce_ms:", config.options.trigger.debounce_ms)
  print("  - server host:", config.options.server.host)
  print("  - server port:", config.options.server.port)
  
  
  local client = require('nsug.client')
  print("✓ Client loaded")
  print("  - base_url:", client.base_url)
  
  
  vim.fn.jobstart({
    "curl", "-s", "--max-time", "2",
    client.base_url .. "/health"
  }, {
    stdout_buffered = true,
    on_exit = function(_, exit_code)
      if exit_code == 0 then
        print("✓ Server is responding")
      else
        print("✗ Server is NOT responding (exit code:", exit_code .. ")")
        print("  Try running: require('nsug').start_server()")
      end
    end,
  })
  
  
  local ghost = require('nsug.ghost')
  print("✓ Ghost module loaded")
  print("  - accept_key:", ghost.accept_key)
  print("  - dismiss_key:", ghost.dismiss_key)
  
  
  local trigger = require('nsug.trigger')
  print("✓ Trigger module loaded")
  print("  - min_chars:", trigger.min_chars)
  print("  - debounce_ms:", trigger.debounce_ms)
  
  print("\n=== Enable debug logging ===")
  print("Run: export NSUG_LOG_LEVEL=debug")
  print("Or in Neovim: vim.log.levels.DEBUG")
  
  print("\n=== Test completion ===")
  print("1. Open a file (e.g., test.js)")
  print("2. Type: function test() {")
  print("3. Wait", config.options.trigger.debounce_ms, "ms")
  print("4. You should see ghost text suggestion")
  print("5. Press Tab to accept")
end

test()
