local util = require("sm.util")

local M = {}

local function parse_frontmatter(lines)
  if lines[1] ~= "---" then
    return nil
  end

  local data = {}
  local index = 2
  while index <= #lines do
    local line = lines[index]
    if line == "---" then
      return data
    end

    local key, value = line:match("^([%w_]+):%s*(.*)$")
    if key then
      if key == "tags" and value == "" then
        local tags = {}
        index = index + 1
        while index <= #lines do
          local item = lines[index]:match("^%s*%-%s*(.+)$")
          if not item then
            index = index - 1
            break
          end
          table.insert(tags, util.strip_quotes(vim.trim(item)))
          index = index + 1
        end
        data.tags = tags
      else
        data[key] = util.strip_quotes(vim.trim(value))
      end
    end

    index = index + 1
  end

  return nil
end

local function heading_from_lines(lines)
  for _, line in ipairs(lines) do
    local heading = line:match("^#%s+(.+)$")
    if heading then
      return heading
    end
  end
end

local function discover_files(root)
  if vim.fn.isdirectory(root) ~= 1 then
    return {}
  end

  return vim.fn.globpath(root, "**/*.md", false, true)
end

local function make_entry(path)
  local lines = vim.fn.readfile(path)
  local frontmatter = parse_frontmatter(lines)
  if not frontmatter or frontmatter.type ~= "task" then
    return nil
  end

  local title = frontmatter.title
  if not title or title == "" then
    title = heading_from_lines(lines) or vim.fn.fnamemodify(path, ":t:r")
  end

  local tags = frontmatter.tags or {}
  local parts = {
    title,
    frontmatter.status or "-",
    frontmatter.priority or "-",
    frontmatter.project or "-",
    frontmatter.goal or "-",
    frontmatter.sprint or "-",
    frontmatter.due_date or "-",
  }

  if #tags > 0 then
    table.insert(parts, table.concat(tags, ","))
  end

  local display = string.format(
    "%s [%s] p:%s proj:%s goal:%s sprint:%s due:%s tags:%s",
    title,
    frontmatter.status or "-",
    frontmatter.priority or "-",
    frontmatter.project or "-",
    frontmatter.goal or "-",
    frontmatter.sprint or "-",
    frontmatter.due_date or "-",
    #tags > 0 and table.concat(tags, ",") or "-"
  )

  return {
    path = path,
    title = title,
    status = frontmatter.status or "",
    priority = frontmatter.priority or "",
    project = frontmatter.project or "",
    goal = frontmatter.goal or "",
    sprint = frontmatter.sprint or "",
    due_date = frontmatter.due_date or "",
    tags = tags,
    display = display,
    ordinal = table.concat(parts, " "),
  }
end

function M.list()
  local root = util.resolve_tasks_root()
  local items = {}

  for _, path in ipairs(discover_files(root)) do
    local item = make_entry(path)
    if item then
      table.insert(items, item)
    end
  end

  table.sort(items, function(a, b)
    local a_due = a.due_date ~= "" and a.due_date or "9999-12-31"
    local b_due = b.due_date ~= "" and b.due_date or "9999-12-31"
    if a_due == b_due then
      return a.title:lower() < b.title:lower()
    end
    return a_due < b_due
  end)

  return items
end

return M

