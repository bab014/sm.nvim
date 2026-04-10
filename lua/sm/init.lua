local config = require("sm.config")
local lsp = require("sm.lsp")
local pickers = require("sm.pickers")
local util = require("sm.util")

local M = {}

local function input(prompt, default, on_confirm)
  vim.ui.input({
    prompt = prompt,
    default = default,
  }, on_confirm)
end

local function parse_created_path(output)
  for line in vim.gsplit(output or "", "\n", { plain = true }) do
    local path = line:match("^created task .- at (.+)$")
    if path then
      return vim.fn.fnamemodify(path, ":p")
    end
  end
end

function M.setup(opts)
  local state = config.setup(opts)
  if state.enable_lsp then
    lsp.enable()
  end
end

function M.create_task()
  local default_due_date = os.date("%Y-%m-%d", os.time() + (7 * 24 * 60 * 60))

  input("Task title: ", "", function(title)
    title = vim.trim(title or "")
    if title == "" then
      return
    end

    input("Due date (YYYY-MM-DD): ", default_due_date, function(due_date)
      due_date = vim.trim(due_date or "")
      input("Tags (comma separated): ", "", function(raw_tags)
        local args = { "new", "task", "--title", title, "--no-edit" }
        if due_date ~= "" then
          vim.list_extend(args, { "--due-date", due_date })
        end

        local tags = vim.split(raw_tags or "", ",", { trimempty = true })
        for _, tag in ipairs(tags) do
          tag = vim.trim(tag)
          if tag ~= "" then
            vim.list_extend(args, { "--tags", tag })
          end
        end

        local result, err = util.run_sm(args)
        if not result then
          util.notify(err, vim.log.levels.ERROR)
          return
        end

        local path = parse_created_path(result.stdout)
        if not path then
          util.notify("Task created, but the file path could not be parsed", vim.log.levels.WARN)
          return
        end

        util.edit(path)
      end)
    end)
  end)
end

function M.list_tasks(opts)
  pickers.list_tasks(opts or {})
end

function M.enable_lsp()
  lsp.enable()
  util.notify("Santa Monica LSP enabled for markdown files in the tasks root")
end

return M

