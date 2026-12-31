local loader = require("luatemplate.loader")
local utils = require("luatemplate.utils")

local M = {}

local function run_template(template_name, ctx)
  local template_fn = loader.load_template(template_name)

  local lines = template_fn(ctx)

  if type(lines) == "string" then
    lines = vim.split(lines, "\n", true)
  end

  return lines
end

local function apply_lines(bufnr, lines, ctx)
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)

  if ctx.filename and ctx.filename ~= "" and not ctx.filename:match("[\n\r]") then
    if vim.api.nvim_buf_get_name(bufnr) ~= ctx.filename then
      vim.api.nvim_buf_set_name(bufnr, ctx.filename)
    end
  end

  if ctx.cursor then
    pcall(vim.api.nvim_win_set_cursor, 0, ctx.cursor)
  end
end

local function apply_with_context(template_name, ctx)
  local bufnr = ctx.bufnr
  local callbacks = {}

  function ctx:template(name)
    return run_template(name, self)
  end

  function ctx:on_apply(fn)
    assert(type(fn) == "function", "ctx:on_apply expects a function")
    table.insert(callbacks, fn)
  end

  local co = coroutine.create(function()
    local lines = run_template(template_name, ctx)
    apply_lines(bufnr, lines, ctx)

    if #callbacks > 0 then
      vim.schedule(function()
        for _, fn in ipairs(callbacks) do
          local ok, err = xpcall(fn, debug.traceback)
          if not ok then
            utils.notify_error(err)
          end
        end
      end)
    end
  end)

  utils.safe_resume(co)
end

function M.create_buffer_from_template(template_name)
  local bufnr = vim.api.nvim_create_buf(true, false)

  local ctx = {
    filename = nil,
    cwd = vim.fn.getcwd(),
    bufnr = bufnr,
  }
  vim.api.nvim_set_current_buf(bufnr)

  apply_with_context(template_name, ctx)
end

function M.apply_template(template_name, bufnr)
  if not bufnr or bufnr == 0 then
    bufnr = vim.api.nvim_get_current_buf()
  end

  local ctx = {
    filename = vim.api.nvim_buf_get_name(bufnr),
    cwd = vim.fn.getcwd(),
    bufnr = bufnr,
    buffer_content = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false),
  }

  apply_with_context(template_name, ctx)
end

return M
