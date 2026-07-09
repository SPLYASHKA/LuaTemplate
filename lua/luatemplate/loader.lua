local config = require("luatemplate.config")

local M = {}

function M.get_templates()
  if vim.fn.isdirectory(config.templates_dir) == 0 then
    return {}
  end

  local templates = {}
  for name, type in vim.fs.dir(config.templates_dir, {
    depth = math.huge,
    skip = function(dir_name)
      return dir_name:match("^_")
    end,
  }) do
    if type == "file" and not vim.fs.basename(name):match("^_") then
      table.insert(templates, name)
    end
  end
  return templates
end

function M.load_template(template_name)
  local template_path = config.templates_dir .. "/" .. template_name
  if template_name:match("%.lua$") then
    return dofile(template_path) -- returns a function(ctx)
  else
    local lines = vim.fn.readfile(template_path)
    return function(ctx)
      return lines
    end
  end
end

return M
