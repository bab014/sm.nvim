local config = require("sm.config")

local M = {}

local yaml_cache = {}

local function normalize_path(path)
  if not path or path == "" then
    return nil
  end

  path = vim.fn.expand(path)
  return vim.fn.fnamemodify(path, ":p")
end

local function resolve_value(value)
  if type(value) == "function" then
    return value()
  end
  return value
end

local function parse_simple_yaml(path)
  local normalized = normalize_path(path)
  if not normalized then
    return nil
  end

  if yaml_cache[normalized] ~= nil then
    return yaml_cache[normalized]
  end

  if vim.fn.filereadable(normalized) ~= 1 then
    yaml_cache[normalized] = false
    return nil
  end

  local ok, lines = pcall(vim.fn.readfile, normalized)
  if not ok then
    yaml_cache[normalized] = false
    return nil
  end

  local data = {}
  for _, line in ipairs(lines) do
    local key, value = line:match("^([%w_]+):%s*(.-)%s*$")
    if key and value ~= "" then
      data[key] = M.strip_quotes(value)
    end
  end

  yaml_cache[normalized] = data
  return data
end

function M.resolve_config_path()
  local value = resolve_value(config.get().config_path)
  local path = normalize_path(value)
  if path and vim.fn.filereadable(path) == 1 then
    return path
  end
  return nil
end

function M.resolve_tasks_root()
  local value = resolve_value(config.get().tasks_root)
  if value and value ~= "" then
    return normalize_path(value)
  end

  local config_path = M.resolve_config_path()
  local cfg = parse_simple_yaml(config_path)
  local root = cfg and cfg.tasks_root
  if root and root ~= "" then
    root = vim.fn.expand(root)
    if not vim.startswith(root, "/") then
      root = vim.fs.joinpath(vim.fs.dirname(config_path), root)
    end
    return normalize_path(root)
  end

  return normalize_path(vim.fs.joinpath(vim.fn.getcwd(), "tasks"))
end

function M.resolve_project_root()
  local tasks_root = M.resolve_tasks_root()
  if not tasks_root then
    return nil
  end
  return vim.fs.dirname(tasks_root)
end

function M.notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "sm.nvim" })
end

local function normalize_command(spec)
  if type(spec) == "function" then
    return normalize_command(spec())
  end

  if type(spec) == "string" then
    return { cmd = { spec } }
  end

  if vim.islist(spec) then
    return { cmd = vim.deepcopy(spec) }
  end

  if type(spec) == "table" and vim.islist(spec.cmd) then
    return {
      cmd = vim.deepcopy(spec.cmd),
      cwd = spec.cwd,
    }
  end

  return nil
end

function M.resolve_sm_runtime()
  local cfg = config.get()
  local explicit = normalize_command(cfg.sm_command)
  if explicit then
    return explicit
  end

  if vim.fn.executable("sm") == 1 then
    return { cmd = { "sm" } }
  end

  local repo_root = normalize_path(cfg.santa_monica_root)
  if repo_root and vim.fn.isdirectory(repo_root) == 1 and vim.fn.executable("go") == 1 then
    return {
      cmd = { "go", "run", "./cmd/sm" },
      cwd = repo_root,
    }
  end

  return nil
end

function M.build_sm_command(args)
  local runtime = M.resolve_sm_runtime()
  if not runtime then
    return nil, "could not resolve a Santa Monica CLI command"
  end

  local tasks_root = M.resolve_tasks_root()
  if not tasks_root then
    return nil, "could not resolve a tasks root"
  end

  local cmd = vim.deepcopy(runtime.cmd)
  local config_path = M.resolve_config_path()
  if config_path then
    vim.list_extend(cmd, { "--config", config_path })
  end
  vim.list_extend(cmd, { "--tasks", tasks_root })
  vim.list_extend(cmd, args or {})

  return {
    cmd = cmd,
    cwd = runtime.cwd,
    tasks_root = tasks_root,
    config_path = config_path,
  }
end

function M.run_sm(args)
  local command, err = M.build_sm_command(args)
  if not command then
    return nil, err
  end

  if not vim.system then
    return nil, "sm.nvim requires Neovim with vim.system support"
  end

  local result = vim.system(command.cmd, {
    cwd = command.cwd,
    text = true,
  }):wait()

  if result.code ~= 0 then
    local stderr = vim.trim(result.stderr or "")
    if stderr == "" then
      stderr = "Santa Monica command failed"
    end
    return nil, stderr
  end

  return {
    stdout = result.stdout or "",
    stderr = result.stderr or "",
    tasks_root = command.tasks_root,
    cwd = command.cwd,
    cmd = command.cmd,
  }
end

function M.strip_quotes(value)
  if not value then
    return value
  end

  return (value:gsub('^"(.*)"$', "%1"):gsub("^'(.*)'$", "%1"))
end

function M.edit(path)
  vim.cmd.edit(vim.fn.fnameescape(path))
end

return M
