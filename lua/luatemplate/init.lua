local M = {}

M.setup = require("luatemplate.config").setup

local loader = require("luatemplate.loader")
local picker = require("luatemplate.picker")
local buffer = require("luatemplate.buffer")

M.load_template = loader.load_template
M.ui_select = picker.ui_select
M.ui_input = picker.ui_input
M.pick_template = picker.pick_template
M.create_buffer_from_template = buffer.create_buffer_from_template
M.apply_template = buffer.apply_template

return M
