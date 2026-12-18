-- DEFAULT:
-- statusline=%<%f%( %h%w%m%r%{ v:lua.require('vim._core.util').term_exitcode() }%)%= %(%-10S %)%{ &busy > 0 ? '◐ ' : '' }
-- %(%{ luaeval('(package.loaded[''vim.ui''] and vim.api.nvim_get_current_win() == tonumber(vim.g.actual_curwin or -1) and
-- vim.ui.progress_status()) or '''' ')} %)%{% luaeval('(package.loaded[''vim.diagnostic''] and next(vim.diagnostic.count(0))
-- and vim.diagnostic.status() .. '' '') or '''' ') %}%(%k %)%{% &ruler ? &rulerformat : '' %}

---@class tiny.statusline.Component.Opts
---@field val string
---@field hl? string
---@field lpad? integer
---@field rpad? integer
---@field optional? boolean

---@alias tiny.statusline.ComponentDefinition
---| tiny.statusline.Component
---| fun():tiny.statusline.Component
---| tiny.statusline.ComponentFactory

-- TODO: Refactor this into it's own customisable library/plugin (partially addressed now it has an iffy setup function)

-- If a component is a function, it is re-evaluated on every render.
-- If a component is a table, it is static.

---@class tiny.statusline.Component : tiny.statusline.Component.Opts
local Component = {}

---@param opts tiny.statusline.Component.Opts
---@return tiny.statusline.Component
function Component.new(opts)
  return setmetatable(vim.tbl_extend("force", {}, opts), { __index = Component })
end

---@param hl string
function Component:set_hl(hl)
  self.hl = hl
  return self
end

---@param n integer
function Component:set_lpad(n)
  self.lpad = n
  return self
end

---@param n integer
function Component:set_rpad(n)
  self.rpad = n
  return self
end

---@param optional boolean
function Component:set_optional(optional)
  self.optional = optional
  return self
end

function Component:toggle_optional()
  self.optional = self.optional and false or true
  return self
end

---Sets `hl` to `StatusLineNC`.
---
---See `:h hl-StatusLineNC`.
---@return tiny.statusline.Component
function Component:to_inactive()
  return self:set_hl("StatusLineNC")
end

---Modify a component.
---
---WARNING: This is an experimental feature.
---@param fn fun(component: tiny.statusline.Component)
---@return tiny.statusline.Component
---@private Experimental
function Component:modify(fn)
  fn(self)
  return self
end

---@class tiny.statusline.ComponentFactory
---@field private factory fun(): tiny.statusline.Component
---@field private modifiers fun(component: tiny.statusline.Component)[]
local ComponentFactory = {}

---@param factory fun():tiny.statusline.Component
---@return tiny.statusline.ComponentFactory
function ComponentFactory.new(factory)
  return setmetatable({
    factory = factory,
    modifiers = {},
  }, { __index = ComponentFactory, __metatable = "factory" })
end

---@param fn fun(component: tiny.statusline.Component)
---@return tiny.statusline.ComponentFactory
function ComponentFactory:modify(fn)
  table.insert(self.modifiers, fn)
  return self
end

---@return tiny.statusline.Component
---@private
function ComponentFactory:resolve()
  local component = Component.new(self.factory())

  for _, fn in ipairs(self.modifiers) do
    fn(component)
  end

  return component
end

---@param hl string
---@return tiny.statusline.ComponentFactory
function ComponentFactory:set_hl(hl)
  return self:modify(function(c)
    -- c.hl = hl
    c:set_hl(hl)
  end)
end

---@return tiny.statusline.ComponentFactory
function ComponentFactory:to_inactive()
  return self:set_hl "StatusLineNC"
end


local M = {}

---Component builder.
M.Component = Component

---Preset components
-- TODO: Due to the padding, you can't really put some of these in certain orders. This needs to be fixed.
M.components = {}

---@return tiny.statusline.ComponentFactory
M.components.mode2 = function()
  return ComponentFactory.new(M.components.mode())
end

---@return fun():tiny.statusline.Component
M.components.mode = function()
  -- TODO: Ensure that tiny.mode is available at this point.
  -- If it is not available, should we:
  --  a. error now
  --  b. return a default, error component

  -- return function()
  --   return Component.new {
  --     val = "INVALID MODE",
  --     hl = "ErrorMsg",
  --   }
  -- end

  local Mode = require "tiny.mode"

  return function()
    local mode = Mode.get_mode_info()
    return Component.new {
      val = mode.mode,
      hl = mode.hl,
      lpad = 1,
      rpad = 1,
    }
  end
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

---@param c tiny.statusline.ComponentDefinition
---@return tiny.statusline.Component
local function resolve_component(c)
  if getmetatable(c) == "factory" then
    ---@cast c tiny.statusline.ComponentFactory
    return c:resolve()
  elseif type(c) == "function" then
    return c()
  end
  ---@cast c tiny.statusline.Component
  return c
end

---@param css (tiny.statusline.ComponentDefinition)[][]
---@return tiny.statusline.Component[][]
local function resolve_components(css)
  return vim.iter(css):map(function(cs)
    return vim.iter(cs):map(resolve_component):totable()
  end):totable()
end

local Config = {
  ---@type (tiny.statusline.ComponentDefinition)[][]
  active = {},

  ---@type (tiny.statusline.ComponentDefinition)[][]
  inactive = {},
}

M.render = function()
  local components = resolve_components(is_active() and Config.active or Config.inactive)
  return render_components(components)
end


---@class tiny.statusline.Opts
---@field active? (tiny.statusline.ComponentDefinition)[][]
---@field inactive? (tiny.statusline.ComponentDefinition)[][]

---@param opts tiny.statusline.Opts
M.setup = function(opts)
  Config.active = opts.active or {}
  Config.inactive = opts.inactive or {}

  -- TODO: Handle laststatus = 3
  -- TODO: Set statusline here
  -- vim.o.statusline  = "%{%v:lua.require'tiny.statusline'.render()%}"
end

return M
