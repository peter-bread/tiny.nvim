---@class tiny.mode
local M = {}

---@alias tiny.mode.Mode
---| "normal"
---| "insert
---| "visual"
---| "v-line"
---| "v-block"
---| "select"
---| "o-pending"
---| "s-line"
---| "s-block"
---| "replace"
---| "v-replace"
---| "command"
---| "ex"
---| "confirm"
---| "more"
---| "shell"
---| "terminal"

---@type table<string, tiny.mode.Mode>
-- \22 => CTRL-V
-- \19 => CTRL-S
-- Use `:h i_CTRL-V` followed by the character, then use `:h :ascii` to get the decimal value.
local modes = {
  n         = "normal",
  no        = "o-pending",
  nov       = "o-pending",
  noV       = "o-pending",
  ["no\22"] = "o-pending",
  niI       = "normal",
  niR       = "normal",
  niV       = "normal",
  nt        = "normal",
  ntT       = "normal",
  v         = "visual",
  vs        = "visual",
  V         = "v-line",
  Vs        = "v-line",
  ["\22"]   = "v-block",
  ["\22s"]  = "v-block",
  s         = "select",
  S         = "s-line",
  ["\19"]   = "s-block",
  i         = "insert",
  ic        = "insert",
  ix        = "insert",
  R         = "replace",
  Rc        = "replace",
  Rx        = "replace",
  Rv        = "v-replace",
  Rvc       = "v-replace",
  Rvx       = "v-replace",
  c         = "command",
  cr        = "command",
  cv        = "ex",
  -- (deprecated with ui2) Hit-enter prompt
  -- r        = "prompt"
  rm        = "more",
  ["r?"]    = "confirm",
  ["!"]     = "shell",
  t         = "terminal",
}

---@alias tiny.mode.Highlight
---| "Normal"
---| "Insert"
---| "Command"
---| "Visual"
---| "Replace"
---| "Inactive"
---| "" Default

---@type table<tiny.mode.Mode, tiny.mode.Highlight>
local colors = {
  ["normal"]    = "Normal",
  ["insert"]    = "Insert",
  ["visual"]    = "Visual",
  ["v-line"]    = "Visual",
  ["v-block"]   = "Visual",
  ["select"]    = "",
  ["o-pending"] = "",
  ["s-line"]    = "",
  ["s-block"]   = "",
  ["replace"]   = "Replace",
  ["v-replace"] = "Replace",
  ["command"]   = "Command",
  ["ex"]        = "Command",
  ["confirm"]   = "",
  ["more"]      = "",
  ["shell"]     = "Command",
  ["terminal"]  = "Command",
}

---@return tiny.statusline.Component
---@deprecated
function M.statusline_component()
  local raw_mode = vim.api.nvim_get_mode().mode
  local mode = modes[raw_mode]
  local hl = "StatusLine" .. colors[mode]
  local Component = require "tiny.statusline" .Component
  return Component.new { val = mode }:set_hl(hl):set_lpad(1):set_rpad(1)
end

---@return { mode: tiny.mode.Mode, hl: string }
M.get_mode_info = function()
  local raw_mode = vim.api.nvim_get_mode().mode
  local mode = modes[raw_mode]
  local hl = "StatusLine" .. colors[mode]
  return { mode = mode, hl = hl }
end

return M
