vim.opt.rtp:append("./lua")
local config = require("nsug.config")
local init = require("nsug.init")
config.setup({})
init.setup({})
print("Resolved server binary:", config.options.server.bin)
if config.options.server.bin then
  local f = io.open(config.options.server.bin, "r")
  if f then
    print("File exists and is readable")
    f:close()
  else
    print("File does NOT exist or is not readable")
  end
  local executable = vim.fn.executable(config.options.server.bin)
  print("Executable (vim.fn.executable):", executable)
else
  print("Server binary path is nil")
end