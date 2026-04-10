local M = {}

local defaults = {
  santa_monica_root = "/home/bret/repos/santa-monica",
  config_path = function()
    return vim.fs.joinpath(vim.fn.expand("~"), ".config", "sm", ".sm.yaml")
  end,
  tasks_root = nil,
  sm_command = nil,
  enable_lsp = false,
}

local state = vim.deepcopy(defaults)

local function merge_value(current, incoming)
  if incoming == nil then
    return current
  end
  return incoming
end

function M.get()
  return state
end

function M.setup(opts)
  opts = opts or {}
  state = {
    santa_monica_root = merge_value(defaults.santa_monica_root, opts.santa_monica_root),
    config_path = merge_value(defaults.config_path, opts.config_path),
    tasks_root = merge_value(defaults.tasks_root, opts.tasks_root),
    sm_command = merge_value(defaults.sm_command, opts.sm_command),
    enable_lsp = merge_value(defaults.enable_lsp, opts.enable_lsp),
  }
  return state
end

return M
