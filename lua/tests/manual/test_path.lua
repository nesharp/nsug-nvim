local config = require("nsug.config")
local init = require("nsug.init")

config.setup({})
init.setup({})

print("Server bin:", config.options.server.bin)
if config.options.server.bin then
  print("Executable:", vim.fn.executable(config.options.server.bin))
else
  print("Server bin is nil")
end