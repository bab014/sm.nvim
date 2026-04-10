local util = require("sm.util")

local M = {
  augroup = nil,
}

local function buf_in_tasks_root(bufnr, tasks_root)
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == "" or not tasks_root then
    return false
  end

  local normalized = vim.fn.fnamemodify(name, ":p")
  return vim.startswith(normalized, tasks_root)
end

local function start_client(bufnr)
  local command, err = util.build_sm_command({ "lsp" })
  if not command then
    util.notify(err, vim.log.levels.ERROR)
    return
  end

  if not buf_in_tasks_root(bufnr, command.tasks_root) then
    return
  end

  vim.lsp.start({
    name = "santa_monica",
    cmd = command.cmd,
    cmd_cwd = command.cwd,
    root_dir = util.resolve_project_root(),
  }, {
    bufnr = bufnr,
  })
end

function M.enable()
  if M.augroup then
    return
  end

  M.augroup = vim.api.nvim_create_augroup("sm.nvim.lsp", { clear = true })
  vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
    group = M.augroup,
    pattern = "*.md",
    callback = function(args)
      start_client(args.buf)
    end,
  })
end

return M

