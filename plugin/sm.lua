local sm = require("sm")

vim.api.nvim_create_user_command("SMCreateTask", function()
  sm.create_task()
end, {
  desc = "Create a Santa Monica task",
})

vim.api.nvim_create_user_command("SMListTasks", function(opts)
  sm.list_tasks({ query = opts.args })
end, {
  desc = "List Santa Monica tasks",
  nargs = "?",
})

vim.api.nvim_create_user_command("SMEnableLsp", function()
  sm.enable_lsp()
end, {
  desc = "Enable the Santa Monica LSP for markdown task files",
})

