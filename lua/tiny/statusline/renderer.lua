local Component = require "tiny.statusline.component"

local M = {}

---@param css (tiny.statusline.Component)[][]
---@return string
local function render_components(css)
  return vim.iter(css):map(function(cs)
    return vim.iter(cs):map(Component.render):join("")
  end):join("%=")
end

---@param css (tiny.statusline.Component)[][]
---@return tiny.statusline.Component[][]
local function resolve_components(css)
  return vim.iter(css):map(function(cs)
    return vim.iter(cs):map(Component.resolve):totable()
  end):totable()
end

---@param css tiny.statusline.Component[][]
---@return string
function M.render(css)
  return render_components(resolve_components(css))
end

return M
