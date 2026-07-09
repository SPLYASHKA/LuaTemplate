local utils = require("luatemplate.utils")

local c = {
  templates_dir = vim.fn.stdpath("config") .. "/templates",
}

function c.setup(opts)
  opts = opts or {}
  for k, v in pairs(opts) do
    c[k] = v
  end

  if vim.fn.isdirectory(c.templates_dir) == 0 then
    utils.notify_warn(string.format("templates dir %s not found", c.templates_dir))
  end
end

return c
