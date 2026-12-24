-- DEFAULT:
-- statusline=%<%f%( %h%w%m%r%{ v:lua.require('vim._core.util').term_exitcode() }%)%= %(%-10S %)%{ &busy > 0 ? '◐ ' : '' }
-- %(%{ luaeval('(package.loaded[''vim.ui''] and vim.api.nvim_get_current_win() == tonumber(vim.g.actual_curwin or -1) and
-- vim.ui.progress_status()) or '''' ')} %)%{% luaeval('(package.loaded[''vim.diagnostic''] and next(vim.diagnostic.count(0))
-- and vim.diagnostic.status() .. '' '') or '''' ') %}%(%k %)%{% &ruler ? &rulerformat : '' %}

---@class tiny.statusline
local M = {}

---Component builder.
M.Component = require "tiny.statusline.component"

---Preset components.
M.components = require "tiny.statusline.components"

---@return boolean
local function is_active()
  local active_win = vim.api.nvim_get_current_win()
  local status_win = tonumber(vim.g.actual_curwin or -1)
  return status_win == active_win
end

local Config = {
  ---@type (tiny.statusline.Component)[][]
  active = {},

  ---@type (tiny.statusline.Component)[][]
  inactive = {},
}

M.render = function()
  local Renderer = require "tiny.statusline.renderer"
  local components = is_active() and Config.active or Config.inactive
  return Renderer.render(components)
end

---@class tiny.statusline.Opts
---@field active? (tiny.statusline.Component)[][]
---@field inactive? (tiny.statusline.Component)[][]

---@param opts tiny.statusline.Opts
M.setup = function(opts)
  Config.active = opts.active or {}
  Config.inactive = opts.inactive or {}

  -- TODO: Handle laststatus = 3
  -- TODO: Set statusline here
  -- vim.o.statusline  = "%{%v:lua.require'tiny.statusline'.render()%}"
end

return M
