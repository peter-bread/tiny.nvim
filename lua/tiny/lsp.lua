-- Until vim.lsp.server is added, use this.
--
-- https://github.com/neovim/neovim/pull/24338

---@alias tiny.lsp.server.callback<T> fun(err: lsp.ResponseError?, result: T)
---@alias tiny.lsp.server.Handler fun(params: any, callback: tiny.lsp.server.callback<any>)

---@alias tiny.lsp.server.Handlers table<vim.lsp.protocol.Method.ClientToServer.Request, tiny.lsp.server.Handler?>

---@class tiny.lsp.server.Opts
---@field handlers? tiny.lsp.server.Handlers
---@field capabilities? lsp.ServerCapabilities

local M = {}

---@param opts tiny.lsp.server.Opts
---@return fun(dispatchers: vim.lsp.rpc.Dispatchers): vim.lsp.rpc.Client
M.server = function(opts)
  local capabilities = opts.capabilities or {}

  ---@type tiny.lsp.server.Handlers
  local handlers = vim.tbl_extend("force", {
    ---@param _ lsp.InitializeParams
    ---@param callback tiny.lsp.server.callback<lsp.InitializeResult>
    initialize = function(_, callback)
      callback(nil, { capabilities = capabilities })
    end,

    ---@param _ nil
    ---@param callback tiny.lsp.server.callback<nil>
    shutdown = function(_, callback)
      callback(nil, nil)
    end,
  }, opts.handlers or {})

  return function(dispatchers)
    local closing = false
    local request_id = 0

    ---@diagnostic disable-next-line: missing-fields
    ---@type vim.lsp.rpc.Client
    local server = {}

    server.request = function(method, params, callback)
      local handler = handlers[method]

      if handler then
        handler(params, callback)
      else
        callback(
          vim.lsp.rpc.rpc_response_error(
            vim.lsp.protocol.ErrorCodes.MethodNotFound,
            ("Method not supported: %s"):format(method)
          ),
          nil,
          request_id
        )
      end

      request_id = request_id + 1
      return true, request_id
    end

    server.notify = function(method, _params)
      if method == "exit" then
        dispatchers.on_exit(0, 0)
      end
      return true
    end

    server.is_closing = function()
      return closing
    end

    server.terminate = function()
      closing = true
    end

    return server
  end
end

return M
