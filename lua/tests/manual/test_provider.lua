package.path = package.path
  .. ";/Users/nesharp/Documents/Pets/nsug-nvim/lua/?.lua"
  .. ";/Users/nesharp/Documents/Pets/nsug-nvim/lua/?/init.lua"

local function assert_eq(actual, expected, message)
  if actual ~= expected then
    error(string.format("%s: expected %s, got %s", message, vim.inspect(expected), vim.inspect(actual)))
  end
end

local client = require("nsug.client")

client.setup({ host = "127.0.0.1", port = 9123 })

client.setup_provider({
  dummy_mode = true,
  dummy_completion = "dummy suggestion",
})

local dummy_response = nil
client.request_completion({ prefix = "pri", suffix = "", filepath = "test.lua" }, function(response)
  dummy_response = response
end)

assert_eq(dummy_response.completion, "dummy suggestion", "dummy provider returns configured completion")

client.setup_provider({
  endpoint = "http://localhost:11434/v1/chat/completions",
  model = "qwen2.5-coder",
  api_key = "secret",
})

local original_json_encode = vim.fn.json_encode
local captured_payload = nil
vim.fn.json_encode = function(payload)
  captured_payload = payload
  return "{}"
end

local original_jobstart = vim.fn.jobstart
vim.fn.jobstart = function(_, opts)
  if opts and opts.on_exit then
    opts.on_exit(nil, 0)
  end
  return 1
end

local callback_value = false
client.request_completion({ prefix = "print", suffix = "", filepath = "test.lua" }, function(response)
  callback_value = response == nil
end)

vim.fn.json_encode = original_json_encode
vim.fn.jobstart = original_jobstart

assert_eq(captured_payload.provider.endpoint, "http://localhost:11434/v1/chat/completions", "provider endpoint forwarded")
assert_eq(captured_payload.provider.model, "qwen2.5-coder", "provider model forwarded")
assert_eq(captured_payload.provider.api_key, "secret", "provider api key forwarded")
assert_eq(callback_value, true, "stubbed request exits without response body")

print("test_provider.lua: ok")
