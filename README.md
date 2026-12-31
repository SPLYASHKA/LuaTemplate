# LuaTemplate

![Demo](./assets/preview.gif)

Dynamic template system for Neovim.
Create new buffers from templates with support for Lua logic, support nested templates, and asynchronous UI selection.

## Features

- Templates as **Lua functions** or **plain text files**.
- Shared **context** for passing data between templates
- Nested templates supported.
- Async selection with vim.ui.select.
- **Recursive** template lookup in subdirectories.
- Apply template to an **existing buffer** or create a new one.

## Setup

### Install

- With your preferred plugin manager

**lazy:**
```lua
{
  "splyashka/LuaTemplate",
  opts = {},
  -- example keymaps
  keys = {
    {
      "<leader>n",
      function()
        require("luatemplate").pick_template()
      end,
      desc = "New from template"
    }
  }
}
```

### Configuration

```lua
require("luatemplate").setup({
  -- default options
  templates_dir = vim.fn.stdpath("config") .. "/templates", -- path to templates
})
```

## Add template

### Template organization

Templates can be organized in subdirectories. The picker will show them as `subdir/template.lua` in the selection list.

> Directories and files prefixed with `_` are hidden from the picker.

### Static text file

> All non `*.lua` files

`example.md` in `templates_dir`:
```
# Example Template
Hello from LuaTemplate!
```

### Lua template (basic)

```lua
return function(ctx)
  ctx.filename = "example.md"

  return {
    "Line 1",
    "Line 2",
    "CWD:" .. ctx.cwd,
    "TIME: " .. os.date()
  }
end
```

or:

```lua
return function(ctx)
  ctx.filename = "multiline_strings.md"

  return [[Line 1
Line 2
Line 3]]
end
```

### Lua template with user choice

```lua
local lt = require("luatemplate")

return function(ctx)
  local options = { "Option A", "Option B", "Option C" }

  local choice = lt.ui_select(options, {
    prompt = "Select option:",
  })

  ctx.filename = "note_" .. choice

  return "You selected: " .. choice
end
```

### Lua template with text input

Use `lt.ui_input(opts)` to wait for text input inside a template. It uses
`vim.ui.input` in a coroutine and falls back to `vim.fn.input` outside one.
Canceling returns `vim.NIL`; submitting an empty input returns `""`.

```lua
local lt = require("luatemplate")

return function(ctx)
  local title = lt.ui_input({ prompt = "Note title: " })
  if title == vim.NIL or title == "" then
    return ctx.buffer_content or {}
  end

  return { "# " .. title }
end
```

### Nested templates
Use `ctx:template(name)` to run another template with the same context and get
its lines. The child can update `ctx` or register `on_apply` callbacks. Its
lines are not inserted separately: the parent decides what to return.

Templates can call each other recursively; be careful to avoid infinite recursion.

> Files and directories prefixed with `_` are hidden from the picker.


`_child.lua`:
```lua
return function(ctx)
  ctx.value = "from child"

  return {
    ctx.heading or "Child line 1",
    "Child line 2",
  }
end
```
`parent.lua`:
```lua
return function(ctx)
  local lines = {
    "Parent line 1",
  }

  vim.list_extend(lines, ctx:template("_child.lua"))

  vim.list_extend(lines, {
    "Parent line 2",
    "Value: " .. ctx.value,
  })

  return lines
end
```

Result:

```
Parent line 1
Child line 1
Child line 2
Parent line 2
Value: from child
```

Use `lt.load_template` if you want to pass a different context instead of
sharing the parent's `ctx`:

```lua
local lt = require("luatemplate")
local child = lt.load_template("_child.lua")
local child_ctx = { heading = "Custom heading" }
local child_lines = child(child_ctx) -- first line: "Custom heading"
```

When calling a template directly, supply any context fields or methods it needs.

### Cursor positioning

Set `ctx.cursor` to move the cursor after the template is applied:

```lua
return function(ctx)
  local lines = {
    "Line 1",
    "Line 2",
    "Line 3",
  }

  ctx.cursor = { #lines, 0 }

  return lines
end
```


### After-apply callbacks

Use `ctx:on_apply(fn)` to run code after the template's lines, filename, and
cursor have been applied. This works for both new and existing buffers.
Callbacks are scheduled outside the template coroutine and run in registration
order. They are skipped if applying the template fails. A callback error is
reported without stopping the remaining callbacks.

```lua
return function(ctx)
  ctx:on_apply(function()
    vim.bo[ctx.bufnr].filetype = "markdown"
  end)

  return { "# Hello from LuaTemplate!" }
end
```

Callbacks receive no arguments. Use `ctx.bufnr` to refer to the target buffer:
it may no longer be the current buffer when the callback runs.

If a template fails before it finishes applying, LuaTemplate removes the newly
created buffer unless it has unsaved changes. Existing buffers are left open,
and errors in `on_apply` do not trigger cleanup.

### Apply template to an existing buffer

Use `apply_template` to replace contents of the current buffer (or a specific one) with a template result:

```lua
-- Replace current buffer with template output
lt.apply_template("my_template.lua")

-- Or target a specific buffer
lt.apply_template("my_template.lua", 5)
```

The template receives the current buffer's content in `ctx.buffer_content`:

```lua
return function(ctx)
  local date = os.date()

  return {
    "-- Generated at " .. date,
    "-- Original " .. #ctx.buffer_content .. " lines",
    unpack(ctx.buffer_content),
  }
end
```

### API

```lua
local lt = require("luatemplate")

-- Pick a template and create a buffer
lt.pick_template()

-- Create a buffer from a specific template (skip picker)
lt.create_buffer_from_template("my_template.lua")

-- Apply a template to an existing buffer
lt.apply_template("my_template.lua")
lt.apply_template("my_template.lua", bufnr)

-- Load template function (can be Lua or static file)
local fn = lt.load_template("my_template.lua")
local lines = fn(ctx)

-- Get list of visible templates (without _ prefix)
local list = lt.get_templates()

-- Async select helper
local choice = lt.ui_select({"A", "B", "C"}, { prompt = "Choose:" })

-- Async text input helper
local title = lt.ui_input({ prompt = "Note title: " })
```

### UI (vim.ui.select and vim.ui.input)

LuaTemplate uses Neovim’s `vim.ui.select` for choices and `vim.ui.input` for
text input inside templates.

This means you can **change the UI globally** by installing another plugin.

**Examples:**

- [telescope-ui-select](https://github.com/nvim-telescope/telescope-ui-select.nvim)
- [snacks.nvim](https://github.com/folke/snacks.nvim)
- [dressing.nvim](https://github.com/stevearc/dressing.nvim)

LuaTemplate automatically uses any overrides those plugins install for
`vim.ui.select` or `vim.ui.input`.

## License

This plugin is released under the **MIT License**. See [LICENSE](./LICENSE) for details.
