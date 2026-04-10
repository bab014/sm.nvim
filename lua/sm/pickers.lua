local tasks = require("sm.tasks")
local util = require("sm.util")

local M = {}

local function open_entry(entry)
  if entry and entry.path then
    util.edit(entry.path)
  end
end

local function telescope_picker(opts)
  local ok_pickers, pickers = pcall(require, "telescope.pickers")
  local ok_finders, finders = pcall(require, "telescope.finders")
  local ok_conf, conf = pcall(require, "telescope.config")
  local ok_actions, actions = pcall(require, "telescope.actions")
  local ok_state, action_state = pcall(require, "telescope.actions.state")

  if not (ok_pickers and ok_finders and ok_conf and ok_actions and ok_state) then
    return false
  end

  local items = tasks.list()
  pickers
    .new(opts or {}, {
      prompt_title = "Santa Monica Tasks",
      default_text = (opts and opts.query) or "",
      finder = finders.new_table({
        results = items,
        entry_maker = function(item)
          return {
            value = item,
            display = item.display,
            ordinal = item.ordinal,
            path = item.path,
          }
        end,
      }),
      previewer = conf.values.file_previewer(opts or {}),
      sorter = conf.values.generic_sorter(opts or {}),
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          actions.close(prompt_bufnr)
          local selection = action_state.get_selected_entry()
          open_entry(selection and selection.value or nil)
        end)
        return true
      end,
    })
    :find()

  return true
end

function M.list_tasks(opts)
  if telescope_picker(opts) then
    return
  end

  local items = tasks.list()
  if #items == 0 then
    util.notify("No Santa Monica tasks found", vim.log.levels.WARN)
    return
  end

  vim.ui.select(items, {
    prompt = "Santa Monica Tasks",
    format_item = function(item)
      return item.display
    end,
  }, open_entry)
end

return M

