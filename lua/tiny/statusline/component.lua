---@class tiny.statusline.Component.Opts
---@field val string
---@field hl? string
---@field lpad? integer
---@field rpad? integer
---@field optional? boolean

---@alias tiny.statusline.Component.Provider fun():tiny.statusline.Component.Opts

---@alias tiny.statusline.Component.Modifier fun(component: tiny.statusline.Component)

---@alias tiny.statusline.Component.Source
---| tiny.statusline.Component.Opts
---| tiny.statusline.Component.Provider

---@class tiny.statusline.Component.Internal
---@field provider? tiny.statusline.Component.Provider
---@field modifiers tiny.statusline.Component.Modifier[]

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
    __newindex = function(self, key, value)
      if key == "_opts" or key == "_internal" then
        rawset(self, key, value)
      else
        self._opts[key] = value
      end
    end})
end

---Modify a component.
---@param fn tiny.statusline.Component.Modifier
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

  return vim.iter(internal.modifiers):fold(Component.new(opts), function(acc, modifier)
    modifier(acc)
    return acc
  end)
end

---@return string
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

return Component
