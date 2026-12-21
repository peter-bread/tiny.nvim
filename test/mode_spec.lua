local t = require "test.testutil"
local n = require "test.functional.testnvim" ()

local describe, it = t.describe, t.it

local test_cwd = assert(vim.uv.cwd())

-- Each test starts Neovim with `-u NONE`, so we need to add this plugin to `:h runtimepath`.
t.before_each(function()
  n.clear()
  n.exec_lua(function()
    -- TODO: migrate to `vim.o` when `vim.opt` is deprecated.
    -- See https://github.com/neovim/neovim/issues/20107
    --
    -- It *could* look something like this, but we'll have to see what the final API looks like:
    -- vim.o.runtimepath = vim.list_set_key(vim.o.runtimepath, test_cwd)

    vim.opt.runtimepath:append(test_cwd)
  end)
end)

---@return { hl: string, mode: tiny.mode.Mode }
local function get_mode_info()
  return n.exec_lua(function()
    local Mode = require "tiny.mode"
    return Mode.get_mode_info()
  end)
end

describe("tiny.mode", function()
  it("get_mode_info works in normal mode", function()
    local mode = get_mode_info()
    t.eq("normal", mode.mode)
  end)

  it("get_mode_info works in insert mode", function()
    n.feed("i")
    n.poke_eventloop()

    -- Verify that Neovim actually entered insert mode.
    t.eq("i", n.eval("mode(1)"))

    local mode = get_mode_info()

    t.eq("insert", mode.mode)

    -- Return to normal mode.
    n.feed("<Esc>")
    n.poke_eventloop()

    t.eq("n", n.eval("mode(1)"))
  end)
end)
