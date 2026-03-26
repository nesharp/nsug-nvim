
local info = debug.getinfo(1, "S")
print("Source:", info.source)

if info.source and info.source:sub(1,1) == "@" then
  local plugin_path = info.source:sub(2)
  local plugin_dir = plugin_path:match("(.*/)") or ""
  local plugin_root = plugin_dir:match("(.*/.*/)") or ""
  local server_bin = plugin_root .. "../nsug-server/target/debug/nsug-server"
  print("Server binary path:", server_bin)
  
  local f = io.open(server_bin, "r")
  if f then
    print("Server binary EXISTS and is readable")
    f:close()
  else
    print("Server binary does NOT exist or is not readable")
  end
  
  local executable = vim and vim.fn.executable(server_bin) or 0
  print("Executable check:", executable)
else
  print("Not a file source")
end
