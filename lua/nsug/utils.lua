local M = {}

M.log_levels = {
  DEBUG = vim.log.levels.DEBUG,
  INFO = vim.log.levels.INFO,
  WARN = vim.log.levels.WARN,
  ERROR = vim.log.levels.ERROR,
}

local config = require("nsug.config")

local function shorten(text, limit)
  if text == nil then
    return "nil"
  end

  text = tostring(text):gsub("\n", "\\n")
  limit = limit or 160
  if #text <= limit then
    return text
  end

  return text:sub(1, limit) .. "..."
end

function M.inspect(value)
  return vim.inspect(value)
end

function M.preview_text(text, limit)
  return shorten(text, limit)
end

function M.mask_secret(value)
  if value == nil or value == "" then
    return "none"
  end

  local text = tostring(value)
  if #text <= 6 then
    return string.rep("*", #text)
  end

  return text:sub(1, 3) .. string.rep("*", #text - 6) .. text:sub(-3)
end

function M.log_state(label, value)
  M.debug(label .. ": " .. M.inspect(value))
end

function M.log(level, msg)
  if not config.options.debug and level == M.log_levels.DEBUG then
    return
  end
  
  local prefix = "nsug"
  vim.notify(prefix .. ": " .. msg, level)
end

function M.debug(msg)
  M.log(M.log_levels.DEBUG, msg)
end

function M.info(msg)
  M.log(M.log_levels.INFO, msg)
end

function M.warn(msg)
  M.log(M.log_levels.WARN, msg)
end

function M.error(msg)
  M.log(M.log_levels.ERROR, msg)
end

function M.is_valid_filetype()
  local ft = vim.bo.filetype
  local trigger_opts = config.options.trigger
  
  if #trigger_opts.filetypes == 0 then
    return true
  end
  
  for _, allowed_ft in ipairs(trigger_opts.filetypes) do
    if ft == allowed_ft then
      return true
    end
  end
  
  return false
end

function M.should_trigger()
  if not config.options.trigger.enabled then
    M.debug("trigger skipped: disabled in config")
    return false
  end
  
  if not M.is_valid_filetype() then
    M.debug("trigger skipped: filetype not allowed (" .. tostring(vim.bo.filetype) .. ")")
    return false
  end
  
  local line_count = vim.api.nvim_buf_line_count(0)
  if line_count > config.options.trigger.max_lines then
    M.debug("buffer too large: " .. line_count .. " lines")
    return false
  end
  
  return true
end

function M.truncate_text(text, max_lines)
  return text or ""
end

function M.get_workspace_root(filepath)
  if not filepath or filepath == "" then
    return vim.fn.getcwd()
  end

  local markers = {
    ".git",
    "Cargo.toml",
    "package.json",
    "pyproject.toml",
    "setup.py",
    "go.mod",
    "pom.xml",
    "build.gradle",
    "CMakeLists.txt",
    ".gitignore",
  }

  local root = vim.fs.root(filepath, markers)
  if root and root ~= "" then
    return root
  end

  return vim.fn.fnamemodify(filepath, ":p:h")
end

function M.get_open_workspace_files(workspace_root, current_bufnr)
  local files = {}
  if not workspace_root or workspace_root == "" then
    return files
  end

  local workspace_prefix = vim.fs.normalize(workspace_root)

  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if bufnr ~= current_bufnr and vim.api.nvim_buf_is_loaded(bufnr) then
      local name = vim.api.nvim_buf_get_name(bufnr)
      if name ~= "" and vim.bo[bufnr].buftype == "" then
        local normalized = vim.fs.normalize(name)
        if normalized:sub(1, #workspace_prefix) == workspace_prefix then
          table.insert(files, {
            path = normalized,
            content = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n"),
          })
        end
      end
    end
  end

  return files
end

function M.strip_suffix_overlap(completion, suffix)
  if not completion or completion == "" then
    return ""
  end

  if not suffix or suffix == "" then
    return completion
  end

  local max_overlap = math.min(#completion, #suffix)
  for overlap = max_overlap, 1, -1 do
    if completion:sub(-overlap) == suffix:sub(1, overlap) then
      return completion:sub(1, #completion - overlap)
    end
  end

  return completion
end

function M.strip_prefix_overlap(prefix, completion)
  if not prefix or prefix == "" or not completion or completion == "" then
    return completion or ""
  end

  
  local prefix_lines = {}
  for line in prefix:gmatch("[^\n]*") do
    table.insert(prefix_lines, line)
  end
  
  if prefix_lines[#prefix_lines] == "" then
    table.remove(prefix_lines)
  end
  
  local last_prefix_line = prefix_lines[#prefix_lines] or ""
  
  
  if completion:sub(1, #last_prefix_line) == last_prefix_line then
    return completion:sub(#last_prefix_line + 1)
  end

  
  local max_overlap = math.min(#prefix, #completion)
  for overlap = max_overlap, 1, -1 do
    if prefix:sub(-overlap) == completion:sub(1, overlap) then
      return completion:sub(overlap + 1)
    end
  end

  return completion
end

return M
