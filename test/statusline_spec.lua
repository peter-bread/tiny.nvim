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

describe("tiny.statusline", function()
end)
