local M = {}

local function notify(msg, level)
  vim.schedule(function()
    vim.notify("[LuaTemplate] " .. msg, level)
  end)
end

function M.notify_info(msg)
  notify(msg, vim.log.levels.INFO)
end

function M.notify_warn(msg)
  notify(msg, vim.log.levels.WARN)
end

function M.notify_error(msg)
  notify(msg, vim.log.levels.ERROR)
end

function M.safe_resume(co, ...)
  local ok, result = coroutine.resume(co, ...)
  if not ok then
    M.notify_error(debug.traceback(co, result))
  end
  return result
end

return M
