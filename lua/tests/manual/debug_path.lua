local info = debug.getinfo(1, "S")
print("info.source:", info.source)
if info.source and info.source:sub(1,1) == "@" then
  local plugin_dir = info.source:sub(2):match("(.*/)") or ""
  print("plugin_dir:", plugin_dir)
  local server_bin = plugin_dir .. "../../nsug-server/target/debug/nsug-server"
  print("server_bin:", server_bin)
  print("executable:", vim.fn.executable(server_bin))
else
  print("not a file source")
end
