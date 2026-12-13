-- DEFAULT:
-- statusline=%<%f%( %h%w%m%r%{ v:lua.require('vim._core.util').term_exitcode() }%)%= %(%-10S %)%{ &busy > 0 ? '◐ ' : '' }
-- %(%{ luaeval('(package.loaded[''vim.ui''] and vim.api.nvim_get_current_win() == tonumber(vim.g.actual_curwin or -1) and
-- vim.ui.progress_status()) or '''' ')} %)%{% luaeval('(package.loaded[''vim.diagnostic''] and next(vim.diagnostic.count(0))
-- and vim.diagnostic.status() .. '' '') or '''' ') %}%(%k %)%{% &ruler ? &rulerformat : '' %}

---@class tiny.stl.Component
---@field val string
---@field hl? string
---@field lpad? integer
---@field rpad? integer
---@field optional? boolean

-- TODO: Refactor this into it's own customisable library/plugin

local M = {}

local mode = require "tiny.mode" .statusline_component

---@type tiny.stl.Component
local file = {
  val = "%f",
  lpad = 1,
}

---@type tiny.stl.Component
local extra_file = {
  val = "%h%w%m%r",
  lpad = 1,
  optional = true,
}

-- TODO: Extract this into its own component function (like mode) to apply different highlight groups based on exit code
-- i.e. 0 should be green/blue, anything else should be red.
---@type tiny.stl.Component
local exit_code = {
  val = "%{ v:lua.require('vim._core.util').term_exitcode() }",
  lpad = 1, -- make this 0 to be like default
  optional = true,
}

---@type tiny.stl.Component
local loc = {
  val = "%l:%c | %P",
  lpad = 1,
  rpad = 1,
}

---@type tiny.stl.Component
local diagnostics = {
  val = "%{% v:lua.vim.diagnostic.status() %}",
  optional = true,
}

---@type tiny.stl.Component
local ft = {
  val = "%y",
  lpad = 1,
}

---@param c tiny.stl.Component
---@return string
local function component(c)
  return "%#" .. (c.hl or "StatusLine") .. "#"
    .. (c.optional and "%(" or "") .. (" "):rep(c.lpad or 0) .. c.val .. (" "):rep(c.rpad or 0) .. (c.optional and "%)" or "")
end

---@param css (tiny.stl.Component)[][]
local function components_to_string(css)
  return vim.iter(css):map(function(cs)
    return vim.iter(cs):map(component):join("")
  end):join("%=")
end

-- TODO: Don't use these -- don't want unnecessary coupling
-- ---@param c tiny.stl.Component | fun():tiny.stl.Component
-- ---@return string
-- local function component2(c)
--   if type(c) == "function" then c = c() end
--   return component(c)
-- end
--
-- ---@param css (tiny.stl.Component | fun():tiny.stl.Component)[][]
-- local function components_to_string2(css)
--   return vim.iter(css):map(function(cs)
--     return vim.iter(cs):map(component2):join("")
--   end):join("%=")
-- end

M.render = function()
  local active_win = vim.api.nvim_get_current_win()
  local status_win = tonumber(vim.g.actual_curwin or -1)

  -- TODO: Factor this out into a declarative table too
  if status_win ~= active_win then
    local loc_inactive = vim.deepcopy(loc)
    loc_inactive.hl = "StatusLineNC"
    local ft_inactive = vim.deepcopy(ft)
    ft_inactive.hl = "StatusLineNC"
    return "[Inactive] %f %=" .. component(ft_inactive) .. component(loc_inactive)
  end

  return components_to_string {
    {
      mode(),
      file,
      extra_file,
      exit_code,
    },
    {
      diagnostics,
      ft, -- "%{% &ft %}"
      loc,
    },
  }
end

return M
