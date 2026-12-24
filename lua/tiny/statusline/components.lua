local M = {}

local Component = require "tiny.statusline.component"

M.mode = function()
  local ok, Mode = pcall(require, "tiny.mode")
  if not ok then
    return Component.new { val = "" }
  end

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
M.file = function()
  return Component.new {
    val = "%f",
  }
end

---@return tiny.statusline.Component
M.extra_file = function()
  return Component.new {
    val = "%h%w%m%r",
    optional = true,
  }
end

-- TODO: Extract this into its own component function (like mode) to apply different highlight groups based on exit code
-- i.e. 0 should be green/blue, anything else should be red.
---@return tiny.statusline.Component
M.exit_code = function()
  return Component.new {
    val = "%{ v:lua.require('vim._core.util').term_exitcode() }",
    -- lpad = 1, -- make this 0 to be like default
    optional = true,
  }
end

---@return tiny.statusline.Component
M.loc = function()
  return Component.new {
    -- val = "%l:%c | %P",
    val = "[%l:%c | %P]",
    -- lpad = 1,
    -- rpad = 1,
  }
end

---@return tiny.statusline.Component
M.diagnostics = function()
  return Component.new {
    val = "%{% v:lua.vim.diagnostic.status() %}",
    optional = true,
  }
end

---@return tiny.statusline.Component
M.ft = function()
  return Component.new {
    val = "%y",
  }
end

---@return tiny.statusline.Component
M.inactive = function()
  return Component.new {
    val = "[Inactive]",
  }
  :to_inactive()
end

---@param n integer
---@return tiny.statusline.Component
---@private Experimental
M.padding = function(n)
  return Component.new {
    val = (" "):rep(n)
  }
end

return M
