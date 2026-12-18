-- DEFAULT:
-- statusline=%<%f%( %h%w%m%r%{ v:lua.require('vim._core.util').term_exitcode() }%)%= %(%-10S %)%{ &busy > 0 ? '◐ ' : '' }
-- %(%{ luaeval('(package.loaded[''vim.ui''] and vim.api.nvim_get_current_win() == tonumber(vim.g.actual_curwin or -1) and
-- vim.ui.progress_status()) or '''' ')} %)%{% luaeval('(package.loaded[''vim.diagnostic''] and next(vim.diagnostic.count(0))
-- and vim.diagnostic.status() .. '' '') or '''' ') %}%(%k %)%{% &ruler ? &rulerformat : '' %}

-- TODO: Refactor this into it's own customisable library/plugin (partially addressed now it has an iffy setup function)

-- If a component is a function, it is re-evaluated on every render.
-- If a component is a table, it is static.

---@class tiny.statusline.Component.Opts
---@field val string
---@field hl? string
---@field lpad? integer
---@field rpad? integer
---@field optional? boolean

---@alias tiny.statusline.Component.Provider fun():tiny.statusline.Component.Opts

---@alias tiny.statusline.Component.Source
---| tiny.statusline.Component.Opts
---| tiny.statusline.Component.Provider

---@class tiny.statusline.Component.Internal
---@field provider? tiny.statusline.Component.Provider
---@field modifiers fun(component: tiny.statusline.Component)[]

---@class tiny.statusline.Component : tiny.statusline.Component.Opts
---@field private _opts tiny.statusline.Component.Opts
---@field private _internal tiny.statusline.Component.Internal
local Component = {}

---@param source tiny.statusline.Component.Source
---@return tiny.statusline.Component
function Component.new(source)
  local provider
  local opts

  if type(source) == "function" then
    provider = source
    opts = { val = "" }
  else
    opts = source
  end

  return setmetatable({
    _opts = vim.tbl_extend("force", {}, opts or {}),
    _internal = {
      provider = provider,
      modifiers = {}
    },
  }, {
    __index = function(self, key)
      return rawget(Component, key) or self._opts[key]
    end,
    __new_index = function(self, key, value)
      if key == "_opts" or key == "_internal" then
        rawset(self, key, value)
      else
        self._opts[key] = value
      end
    end})
end


---Modify a component.
---@param fn fun(component: tiny.statusline.Component)
---@return tiny.statusline.Component
function Component:modify(fn)
  if self._internal.provider then
    table.insert(self._internal.modifiers, fn)
  else
    fn(self)
  end
  return self
end

---@param hl string
---@return tiny.statusline.Component
function Component:set_hl(hl)
  return self:modify(function(c)
    c.hl = hl
  end)
end

---@param n integer
---@return tiny.statusline.Component
function Component:set_lpad(n)
  return self:modify(function(c)
    c.lpad = n
  end)
end

---@param n integer
---@return tiny.statusline.Component
function Component:set_rpad(n)
  return self:modify(function(c)
    c.rpad = n
  end)
end

---@param optional boolean
---@return tiny.statusline.Component
function Component:set_optional(optional)
  return self:modify(function(c)
    c.optional = optional
  end)
end

---@return tiny.statusline.Component
function Component:toggle_optional()
  return self:modify(function(c)
    c.optional = not c.optional
  end)
end

---Sets `hl` to `StatusLineNC`.
---
---See `:h hl-StatusLineNC`.
---@return tiny.statusline.Component
function Component:to_inactive()
  return self:set_hl("StatusLineNC")
end

---@return tiny.statusline.Component
---@private
function Component:resolve()
  local internal = self._internal

  if not internal.provider then
    return self
  end

  ---@type tiny.statusline.Component.Opts
  local opts = vim.tbl_extend(
    "force",
    {},
    self._opts,
    internal.provider()
  )

  local component = Component.new(opts)

  for _, fn in ipairs(internal.modifiers) do
    fn(component)
  end

  return component
end

---@class tiny.statusline
local M = {}

---Component builder.
M.Component = Component

---Preset components
-- TODO: Due to the padding, you can't really put some of these in certain orders. This needs to be fixed.
-- ---@type table<string, fun(...):tiny.statusline.Component>
M.components = {}

M.components.mode = function()
  -- TODO: Ensure that tiny.mode is available at this point.
  -- If it is not available, should we:
  --  a. error now
  --  b. return a default, error component

  -- -- Would need to change to use new API
  -- return function()
  --   return Component.new {
  --     val = "INVALID MODE",
  --     hl = "ErrorMsg",
  --   }
  -- end

  local Mode = require "tiny.mode"

  return Component.new(function()
    local mode = Mode.get_mode_info()

    return {
      val = mode.mode,
      hl = mode.hl,
      lpad = 1,
      rpad = 1,
    }
  end)
end

---@return tiny.statusline.Component
M.components.file = function()
  return Component.new {
    val = "%f",
    lpad = 1,
  }
end

---@return tiny.statusline.Component
M.components.extra_file = function()
  return Component.new {
    val = "%h%w%m%r",
    lpad = 1,
    optional = true,
  }
end

-- TODO: Extract this into its own component function (like mode) to apply different highlight groups based on exit code
-- i.e. 0 should be green/blue, anything else should be red.
---@return tiny.statusline.Component
M.components.exit_code = function()
  return Component.new {
    val = "%{ v:lua.require('vim._core.util').term_exitcode() }",
    lpad = 1, -- make this 0 to be like default
    optional = true,
  }
end

---@return tiny.statusline.Component
M.components.loc = function()
  return Component.new {
    -- val = "%l:%c | %P",
    val = "[%l:%c | %P]",
    lpad = 1,
    rpad = 1,
  }
end

---@return tiny.statusline.Component
M.components.diagnostics = function()
  return Component.new {
    val = "%{% v:lua.vim.diagnostic.status() %}",
    optional = true,
  }
end

---@return tiny.statusline.Component
M.components.ft = function()
  return Component.new {
    val = "%y",
    lpad = 1,
  }
end

---@return tiny.statusline.Component
M.components.inactive = function()
  return Component.new {
    val = "[Inactive]",
  }
  :to_inactive()
end

---@param n integer
---@return tiny.statusline.Component
---@private Experimental
M.components.padding = function(n)
  return Component.new {
    val = (" "):rep(n)
  }
end

---@return string
---@private
function Component:render()
  return table.concat {
    "%#" .. (self.hl or "StatusLine") .. "#",
    self.optional and "%(" or "",
    (" "):rep(self.lpad or 0),
    self.val,
    (" "):rep(self.rpad or 0),
    self.optional and "%)" or "",
  }
end

---@param css (tiny.statusline.Component)[][]
---@return string
local function render_components(css)
  return vim.iter(css):map(function(cs)
    return vim.iter(cs):map(Component.render):join("")
  end):join("%=")
end

---@return boolean
local function is_active()
  local active_win = vim.api.nvim_get_current_win()
  local status_win = tonumber(vim.g.actual_curwin or -1)
  return status_win == active_win
end

---@param css (tiny.statusline.Component)[][]
---@return tiny.statusline.Component[][]
local function resolve_components(css)
  return vim.iter(css):map(function(cs)
    return vim.iter(cs):map(Component.resolve):totable()
  end):totable()
end

local Config = {
  ---@type (tiny.statusline.Component)[][]
  active = {},

  ---@type (tiny.statusline.Component)[][]
  inactive = {},
}

M.render = function()
  local components = resolve_components(is_active() and Config.active or Config.inactive)
  return render_components(components)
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
