local M = {}

local config = require("nsug.config")
local utils = require("nsug.utils")

M._server_job_id = nil
M._server_ready = false
M._managed_server = false
M._resolved_server_mode = nil
M._resolved_server_bin = nil
M._last_error = nil
M.base_url = nil
M._indexed_files = {}

local pending_job_id = nil
local cancelled_job_ids = {}
local last_request_id = 0

local uv = vim.uv or vim.loop

local function count_entries(tbl)
  local count = 0
  for _ in pairs(tbl) do
    count = count + 1
  end

  return count
end

local function path_join(...)
  local parts = { ... }
  local cleaned = {}

  for _, part in ipairs(parts) do
    if part and part ~= "" then
      cleaned[#cleaned + 1] = tostring(part):gsub("/+$", "")
    end
  end

  return table.concat(cleaned, "/")
end

local function shell_escape(value)
  return "'" .. tostring(value):gsub("'", [['"'"']]) .. "'"
end

local function read_file(path)
  local handle = io.open(path, "rb")
  if not handle then
    return nil
  end

  local content = handle:read("*a")
  handle:close()
  return content
end

local function expand_home(path)
  if not path or path == "" then
    return path
  end

  if path:sub(1, 2) == "~/" then
    local home = os.getenv("HOME")
    if home and home ~= "" then
      return home .. path:sub(2)
    end
  end

  return path
end

local function normalize_path(path)
  path = expand_home(path)

  if vim.fs and vim.fs.normalize and path then
    return vim.fs.normalize(path)
  end

  return path
end

local function run_command(args)
  if vim.fn.system then
    local output = vim.fn.system(args)
    local code = vim.v and vim.v.shell_error or 0
    if type(output) == "table" then
      output = table.concat(output, "\n")
    end
    return code == 0, output or ""
  end

  local command = {}
  for _, arg in ipairs(args) do
    command[#command + 1] = shell_escape(arg)
  end

  local handle = io.popen(table.concat(command, " ") .. " 2>&1")
  if not handle then
    return false, ""
  end

  local output = handle:read("*a")
  local ok, _, code = handle:close()
  return ok == true or code == 0, output or ""
end

local function ensure_dir(path)
  path = normalize_path(path)
  if not path or path == "" then
    return false
  end

  if vim.fn.mkdir then
    local ok, result = pcall(vim.fn.mkdir, path, "p")
    return ok and (result == 1 or (vim.fn.isdirectory and vim.fn.isdirectory(path) == 1))
  end

  local ok = run_command({ "mkdir", "-p", path })
  return ok
end

local function create_dir(path)
  path = normalize_path(path)
  if not path or path == "" then
    return false
  end

  if vim.fn.isdirectory and vim.fn.isdirectory(path) == 1 then
    return false
  end

  if vim.fn.mkdir then
    local ok, result = pcall(vim.fn.mkdir, path)
    return ok and result == 1
  end

  local ok = run_command({ "mkdir", path })
  return ok
end

local function delete_path(path)
  path = normalize_path(path)
  if not path or path == "" then
    return
  end

  if vim.fn.delete then
    pcall(vim.fn.delete, path, "rf")
    return
  end

  os.remove(path)
end

local function rename_path(from_path, to_path)
  from_path = normalize_path(from_path)
  to_path = normalize_path(to_path)
  if not from_path or not to_path then
    return false
  end

  return os.rename(from_path, to_path)
end

local function wait_for(ms, condition, interval)
  if vim.wait then
    return vim.wait(ms, condition, interval or 100)
  end

  return condition()
end

local function current_server_opts()
  return config.options.server or {}
end

local function plugin_root()
  local source = debug.getinfo(1, "S").source or ""
  if source:sub(1, 1) == "@" then
    source = source:sub(2)
  end

  local root = source:match("^(.*)/lua/nsug/client%.lua$")
  return root or vim.fn.getcwd()
end

local function executable(path)
  path = normalize_path(path)
  if not path or path == "" then
    return false
  end

  return vim.fn.executable(path) == 1
end

local function platform_target()
  if not uv or not uv.os_uname then
    return nil, "unable to detect platform"
  end

  local uname = uv.os_uname()
  local sysname = (uname.sysname or ""):lower()
  local machine = (uname.machine or ""):lower()

  if sysname == "darwin" then
    if machine == "arm64" or machine == "aarch64" then
      return "aarch64-apple-darwin"
    end
    if machine == "x86_64" then
      return "x86_64-apple-darwin"
    end
  end

  if sysname == "linux" then
    if machine == "x86_64" or machine == "amd64" then
      return "x86_64-unknown-linux-gnu"
    end
    if machine == "aarch64" or machine == "arm64" then
      return "aarch64-unknown-linux-gnu"
    end
  end

  return nil, string.format("unsupported platform: %s/%s", sysname, machine)
end

local function release_tag(server_opts)
  local release_opts = server_opts.release or {}
  return release_opts.tag or ("v" .. tostring(server_opts.version))
end

local function release_asset_prefix(server_opts)
  local release_opts = server_opts.release or {}
  return release_opts.asset_prefix or "nsug-server"
end

local function release_asset_name(server_opts, target)
  return string.format("%s-%s-%s", release_asset_prefix(server_opts), release_tag(server_opts), target)
end

local function checksum_asset_name(server_opts)
  local release_opts = server_opts.release or {}
  if release_opts.checksum_asset and release_opts.checksum_asset ~= "" then
    return release_opts.checksum_asset
  end

  return string.format("%s-%s-checksums.txt", release_asset_prefix(server_opts), release_tag(server_opts))
end

local function release_asset_url(server_opts, asset_name)
  local release_opts = server_opts.release or {}
  local tag = release_tag(server_opts)

  if release_opts.download_base_url and release_opts.download_base_url ~= "" then
    return string.format("%s/%s/%s", release_opts.download_base_url:gsub("/+$", ""), tag, asset_name)
  end

  return string.format("https://github.com/%s/releases/download/%s/%s", release_opts.repo, tag, asset_name)
end

local function install_root(server_opts)
  return normalize_path(server_opts.install_dir or path_join(vim.fn.stdpath("data"), "nsug", "bin"))
end

local function installed_binary_path(server_opts, target)
  return path_join(install_root(server_opts), server_opts.version, target, "nsug-server")
end

local function possible_dev_paths()
  local root = plugin_root()
  return {
    path_join(root, "..", "nsug-server", "target", "debug", "nsug-server"),
    path_join(root, "..", "nsug-server", "target", "release", "nsug-server"),
    "~/.local/bin/nsug-server",
    "nsug-server",
  }
end

local function normalize_cmd(cmd)
  if not cmd then
    return nil
  end

  if type(cmd) == "string" then
    return { normalize_path(cmd) }
  end

  local normalized = {}
  for index, part in ipairs(cmd) do
    if index == 1 then
      normalized[#normalized + 1] = normalize_path(part)
    else
      normalized[#normalized + 1] = tostring(part)
    end
  end
  return normalized
end

local function resolve_dev_command(server_opts)
  if server_opts.cmd then
    return normalize_cmd(server_opts.cmd)
  end

  if server_opts.bin then
    return { normalize_path(server_opts.bin) }
  end

  for _, candidate in ipairs(possible_dev_paths()) do
    candidate = normalize_path(candidate)
    if executable(candidate) then
      return { candidate }
    end
  end

  return nil
end

local function resolve_server_mode(server_opts)
  local mode = server_opts.mode or "auto"
  if mode ~= "auto" then
    return mode
  end

  if resolve_dev_command(server_opts) then
    return "dev"
  end

  return "prod"
end

local function checksum_for_file(path)
  local commands = {}
  if executable("shasum") then
    commands[#commands + 1] = { "shasum", "-a", "256", path }
  end
  if executable("sha256sum") then
    commands[#commands + 1] = { "sha256sum", path }
  end

  for _, command in ipairs(commands) do
    local ok, output = run_command(command)
    if ok then
      local checksum = output:match("^([a-fA-F0-9]+)")
      if checksum then
        return checksum:lower()
      end
    end
  end

  return nil
end

local function expected_checksum(checksum_path, asset_name)
  local content = read_file(checksum_path)
  if not content then
    return nil
  end

  for line in content:gmatch("[^\r\n]+") do
    local checksum, filename = line:match("^([a-fA-F0-9]+)%s+[* ]?(%S+)$")
    if checksum and filename == asset_name then
      return checksum:lower()
    end
  end

  return nil
end

local function wait_for_server_ready()
  local server_opts = current_server_opts()
  local timeout = server_opts.startup_timeout_ms or 10000
  local interval = server_opts.healthcheck_interval_ms or 250
  local ready = wait_for(timeout, function()
    return M._check_server_running()
  end, interval)

  M._server_ready = ready
  return ready
end

local function install_lock_dir(bin_path)
  return bin_path .. ".lock"
end

local function acquire_install_lock(lock_dir, bin_path, timeout_ms)
  ensure_dir(vim.fn.fnamemodify(lock_dir, ":h"))

  if create_dir(lock_dir) then
    return true
  end

  local released = wait_for(timeout_ms or 10000, function()
    return (vim.fn.isdirectory and vim.fn.isdirectory(lock_dir) == 0) or executable(bin_path)
  end, 100)

  if executable(bin_path) then
    return false
  end

  if not released then
    return nil, "timed out waiting for server install lock"
  end

  if create_dir(lock_dir) then
    return true
  end

  if executable(bin_path) then
    return false
  end

  return nil, "failed to acquire server install lock"
end

local function release_install_lock(lock_dir)
  delete_path(lock_dir)
end

local function install_server_binary_locked(server_opts, target, bin_path)
  if executable(bin_path) then
    return true
  end

  local bin_dir = vim.fn.fnamemodify(bin_path, ":h")
  local temp_bin = bin_path .. ".download"
  local checksum_path = bin_dir .. "/" .. checksum_asset_name(server_opts)
  local asset_name = release_asset_name(server_opts, target)
  local binary_url = release_asset_url(server_opts, asset_name)
  local checksum_url = release_asset_url(server_opts, checksum_asset_name(server_opts))

  ensure_dir(bin_dir)
  delete_path(temp_bin)

  utils.info("installing nsug server binary")

  local ok, download_output = run_command({
    "curl",
    "-fL",
    "--connect-timeout",
    "10",
    "--max-time",
    tostring(server_opts.download_timeout_ms or 60000),
    "-o",
    temp_bin,
    binary_url,
  })
  if not ok then
    delete_path(temp_bin)
    return false, "failed to download server binary: " .. download_output
  end

  ok, download_output = run_command({
    "curl",
    "-fL",
    "--connect-timeout",
    "10",
    "--max-time",
    tostring(server_opts.download_timeout_ms or 60000),
    "-o",
    checksum_path,
    checksum_url,
  })
  if not ok then
    delete_path(temp_bin)
    return false, "failed to download server checksums: " .. download_output
  end

  local expected = expected_checksum(checksum_path, asset_name)
  if not expected then
    delete_path(temp_bin)
    return false, "missing checksum for downloaded server binary"
  end

  local actual = checksum_for_file(temp_bin)
  if not actual then
    delete_path(temp_bin)
    return false, "failed to compute server binary checksum"
  end

  if expected ~= actual then
    delete_path(temp_bin)
    return false, "server checksum verification failed"
  end

  ok = run_command({ "chmod", "+x", temp_bin })
  if not ok then
    delete_path(temp_bin)
    return false, "failed to mark server binary executable"
  end

  delete_path(bin_path)
  if not rename_path(temp_bin, bin_path) then
    delete_path(temp_bin)
    return false, "failed to finalize installed server binary"
  end

  return executable(bin_path), executable(bin_path) and nil or "installed server binary is not executable"
end

local function ensure_prod_binary(server_opts)
  local target, target_err = platform_target()
  if not target then
    return nil, target_err
  end

  local bin_path = installed_binary_path(server_opts, target)
  if executable(bin_path) then
    return bin_path
  end

  local lock_dir = install_lock_dir(bin_path)
  local lock_acquired, lock_err = acquire_install_lock(lock_dir, bin_path, server_opts.download_timeout_ms)
  if lock_err then
    return nil, lock_err
  end

  if lock_acquired then
    local ok, err = install_server_binary_locked(server_opts, target, bin_path)
    release_install_lock(lock_dir)
    if not ok then
      return nil, err
    end
  end

  if executable(bin_path) then
    return bin_path
  end

  return nil, "server binary is not available after install"
end

local function resolved_server_command()
  local server_opts = current_server_opts()
  local mode = resolve_server_mode(server_opts)
  local base_cmd

  if mode == "dev" then
    base_cmd = resolve_dev_command(server_opts)
    if not base_cmd then
      return nil, nil, "unable to resolve dev server command"
    end
  else
    local bin_path, err = ensure_prod_binary(server_opts)
    if not bin_path then
      return nil, nil, err
    end
    base_cmd = { bin_path }
  end

  local cmd = {}
  for _, arg in ipairs(base_cmd) do
    cmd[#cmd + 1] = arg
  end

  for _, arg in ipairs(server_opts.args or {}) do
    cmd[#cmd + 1] = tostring(arg)
  end

  cmd[#cmd + 1] = "--port"
  cmd[#cmd + 1] = tostring(server_opts.port)

  return cmd, mode, nil
end

function M.setup(server_opts)
  M.base_url = string.format("http://%s:%d", server_opts.host, server_opts.port)
  utils.debug("client setup: base_url=" .. M.base_url)

  if server_opts.auto_start then
    M.start_server()
  end
end

function M._check_server_running()
  local url = M.base_url .. "/health"
  utils.debug("checking server health via " .. url)
  local ok, result = run_command({ "curl", "-s", "--max-time", "1", url })
  if not ok then
    return false
  end

  local healthy = result:match('"status"%s*:%s*"ok"') ~= nil
  utils.debug("server health probe result: healthy=" .. tostring(healthy))
  return healthy
end

function M.install_server_binary()
  local server_opts = current_server_opts()
  local mode = resolve_server_mode(server_opts)

  if mode ~= "prod" then
    return true
  end

  local bin_path, err = ensure_prod_binary(server_opts)
  if not bin_path then
    M._last_error = err
    utils.error(err)
    return false
  end

  M._resolved_server_mode = mode
  M._resolved_server_bin = bin_path
  return true
end

function M.start_server()
  if M._check_server_running() then
    utils.info("server already running, skipping start")
    M._server_ready = true
    M._managed_server = false
    return true
  end

  local cmd, mode, err = resolved_server_command()
  if not cmd then
    M._last_error = err
    utils.error(err)
    return false
  end

  local cwd = nil
  if cmd[1] and cmd[1]:match("/") then
    cwd = vim.fn.fnamemodify(cmd[1], ":h")
  end

  M._resolved_server_mode = mode
  M._resolved_server_bin = cmd[1]
  M._managed_server = true
  M._server_ready = false
  M._last_error = nil

  M._server_job_id = vim.fn.jobstart(cmd, {
    detach = true,
    cwd = cwd,
    on_stdout = function(_, data)
      if data and #data > 0 then
        local output = table.concat(data, "\n")
        if output:lower():match("listening") then
          M._server_ready = true
        end
      end
    end,
    on_stderr = function(_, data)
      if data and #data > 0 then
        local output = table.concat(data, "\n")
        if output:match("already in use") or output:match("Address already in use") then
          vim.defer_fn(function()
            if M._check_server_running() then
              M._server_ready = true
            end
          end, 500)
        elseif output ~= "" then
          M._last_error = output
          utils.error("server stderr: " .. output)
        end
      end
    end,
    on_exit = function(_, code)
      M._server_ready = false
      if code ~= 0 then
        M._last_error = "server exited with code " .. tostring(code)
        utils.warn(M._last_error)
      end
    end,
  })

  if M._server_job_id <= 0 then
    M._last_error = "failed to start server"
    utils.error(M._last_error)
    return false
  end

  utils.info(string.format("server starting via %s mode", mode))
  wait_for_server_ready()
  return true
end

function M.stop_server()
  M.cancel_pending_request()

  if M._managed_server and M._server_job_id then
    pcall(vim.fn.jobstop, M._server_job_id)
  end

  M._server_job_id = nil
  M._server_ready = false
  M._managed_server = false
  utils.info("nsug client detached from daemon")
end

function M.cancel_pending_request()
  if pending_job_id then
    cancelled_job_ids[pending_job_id] = true
    vim.fn.jobstop(pending_job_id)
    pending_job_id = nil
  end
end

function M.is_server_ready()
  return M._server_ready
end

function M.clear_index_cache()
  M._indexed_files = {}
end

function M.reset(opts)
  opts = opts or {}

  M.cancel_pending_request()
  M._server_job_id = nil
  M._server_ready = false
  M._managed_server = false
  M._resolved_server_mode = nil
  M._resolved_server_bin = nil
  M._last_error = nil
  cancelled_job_ids = {}
  last_request_id = 0

  if opts.clear_index_cache then
    M.clear_index_cache()
  end
end

function M.status()
  return {
    server_ready = M._server_ready,
    server_job_id = M._server_job_id,
    base_url = M.base_url,
    pending_request = pending_job_id ~= nil,
    pending_request_job_id = pending_job_id,
    indexed_files_count = count_entries(M._indexed_files),
    managed_server = M._managed_server,
    server_mode = M._resolved_server_mode or resolve_server_mode(current_server_opts()),
    server_bin = M._resolved_server_bin,
    last_error = M._last_error,
  }
end

function M.ensure_server(callback)
  if M._check_server_running() then
    M._server_ready = true
    if callback then
      callback(true)
    end
    return
  end

  local started = M.start_server()
  if not started then
    if callback then
      callback(false)
    end
    return
  end

  local ready = M._check_server_running()
  M._server_ready = ready
  if callback then
    callback(ready)
  end
end

function M.index_file(filepath, workspace_root)
  if not filepath or filepath == "" or vim.fn.filereadable(filepath) ~= 1 then
    return
  end

  local cache_key = filepath .. "||" .. (workspace_root or "")
  local mtime = vim.fn.getftime(filepath)
  if M._indexed_files[cache_key] == mtime then
    return
  end

  M.ensure_server(function(ready)
    if not ready then
      return
    end

    local body = vim.fn.json_encode({
      filepath = filepath,
      workspace_root = workspace_root,
    })

    vim.fn.jobstart({
      "curl", "-s", "-X", "POST",
      "--max-time", "15",
      M.base_url .. "/index",
      "-H", "Content-Type: application/json",
      "-d", body,
    }, {
      detach = true,
      on_exit = function(_, code)
        if code == 0 then
          M._indexed_files[cache_key] = mtime
        else
          utils.debug("index request failed for " .. filepath .. " code=" .. tostring(code))
        end
      end,
    })
  end)
end

function M.request_completion(params, callback)
  last_request_id = last_request_id + 1
  local request_id = last_request_id

  M.ensure_server(function(ready)
    if not ready then
      callback(nil)
      return
    end

    local body = vim.fn.json_encode(params)
    local stdout_chunks = {}

    if pending_job_id then
      utils.debug("client cancelling pending request job=" .. tostring(pending_job_id))
      cancelled_job_ids[pending_job_id] = true
      vim.fn.jobstop(pending_job_id)
      pending_job_id = nil
    end

    utils.log_state("client request #" .. request_id, {
      url = M.base_url .. "/complete",
      filepath = params.filepath,
      workspace_root = params.workspace_root,
      cursor_line = params.cursor_line,
      cursor_col = params.cursor_col,
    })

    pending_job_id = vim.fn.jobstart({
      "curl", "-s", "-X", "POST",
      "--max-time", "30",
      M.base_url .. "/complete",
      "-H", "Content-Type: application/json",
      "-d", body,
    }, {
      stdout_buffered = false,
      on_stdout = function(_, data)
        if data then
          for _, chunk in ipairs(data) do
            if chunk and chunk ~= "" then
              table.insert(stdout_chunks, chunk)
            end
          end
        end
      end,
      on_exit = function(job_id, exit_code)
        local was_cancelled = cancelled_job_ids[job_id] == true
        cancelled_job_ids[job_id] = nil

        if pending_job_id == job_id then
          pending_job_id = nil
        end

        if was_cancelled or exit_code == 143 then
          callback(nil)
          return
        end

        if exit_code ~= 0 then
          callback(nil)
          return
        end

        local result = table.concat(stdout_chunks, "")
        if result == "" then
          callback(nil)
          return
        end

        local ok, decoded = pcall(vim.fn.json_decode, result)
        if not ok or not decoded then
          callback(nil)
          return
        end

        callback(decoded)
      end,
    })
  end)
end

return M
