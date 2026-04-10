local health = vim.health or require("health")
local util = require("sm.util")

local M = {}

function M.check()
  health.start("sm.nvim")

  local config_path = util.resolve_config_path()
  if config_path then
    health.ok("Config file: " .. config_path)
  else
    health.warn("Global config file not found; falling back to explicit tasks_root or cwd/tasks")
  end

  local tasks_root = util.resolve_tasks_root()
  if tasks_root and vim.fn.isdirectory(tasks_root) == 1 then
    health.ok("Tasks root: " .. tasks_root)
  else
    health.warn("Tasks root does not exist yet")
  end

  local runtime = util.resolve_sm_runtime()
  if runtime then
    health.ok("Santa Monica command: " .. table.concat(runtime.cmd, " "))
  else
    health.error("Could not resolve a Santa Monica CLI command")
  end

  if pcall(require, "telescope") then
    health.ok("Telescope available")
  else
    health.warn("Telescope not installed; SMListTasks will fall back to vim.ui.select")
  end
end

return M
