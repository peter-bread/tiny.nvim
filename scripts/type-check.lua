#!/usr/bin/env -S nvim -l

---@class Check
---@field dir string Directory to check.
---@field ignore? string[] Glob patterns that should be ignored.
-- ---@field format? string Output format.

---@class OutputBuf
---@field stdout table
---@field stderr table

-- TODO: Split output into stdout and stderr? or keep combined?
---@class CheckOutput
---@field output string
---@field code integer

---@class ExitCode
local EXIT = {
  SUCCESS = 0,
  FAILURE = 1,
  TIMEOUT = 2,
  FAILED_TO_RUN_EMMYLUA_CHECK = 3,
  INTERRUPTED = 128 + vim.uv.constants.SIGINT
}

local TIMEOUT_MS = 30 * 1000

local cwd = assert(vim.uv.cwd(), "could not get current working directory")

---@return integer File descriptor
---@return string File path
local function generate_emmyrc_json()
  ---@type lspconfig.settings.emmylua_ls
  local Settings = {
    emmylua = {
      runtime = {
        version = "LuaJIT",
        -- requirePattern = {
        --   "?.lua",
        --   "?/init.lua",
        -- },
      },
      workspace = {
        library = vim.api.nvim_get_runtime_file("", true),

        -- Required for Checks.tiny
        -- moduleMap = {
        --   {
        --     pattern = "^tiny[.](.*)$",
        --     replace = "$1",
        --   },
        -- },

        ignoreGlobs = { "*.ignored/**" },
      },
    },
  }

  local data = vim.json.encode(Settings.emmylua)

  local fd, path = vim.uv.fs_mkstemp(vim.fs.joinpath(cwd, ".emmyrc.generated.json.XXXXXXXX"))
  if not fd then
    error("failed to create temporary file: " .. path)
  end

  assert(vim.uv.fs_write(fd, data), "failed to write data to file: " .. path)
  assert(vim.uv.fs_close(fd), "failed to close file:" .. path)

  return fd, path
end

-- TODO: Allow each check to have settings for the config file. This would mean each run of this script generates one file and runs one check.

---@type table<string, Check>
local Checks = {
  ---Check config files, i.e. everything actually used by the Neovim config/plugins.
  config = {
    dir = ".",
    ignore = {
      "test/**",
      ".deps/**",
      "scripts/**",
    },
  },

  ---Check only files in lua/tiny. Currently needs an emmylua moduleMap (see config above)
  -- tiny = {
  --   dir = "./lua/tiny",
  --   ignore = {
  --     "test/**",
  --     ".deps/**",
  --     "scripts/**",
  --   },
  -- },

  ---Check tests.
  test = {
    dir = "./test",
    ignore = {},
  },

  ---Check utilities.
  scripts = {
    dir = "./scripts",
    ignore = {},
  },
}

---Spawns an emmylua_check command as a job.
---@param check Check
---@param path string Path to emmyrc.json
---@param buf OutputBuf
local function emmylua_check(check, path, buf)
  local cmd = {
    "emmylua_check",
    check.dir,
    "-c", path,
    "--warnings-as-errors",
  }

  if check.ignore and #check.ignore > 0 then
    vim.list_extend(cmd, { "-i", table.concat(check.ignore, ",") })
  end

  -- if check.format then
  --   vim.list_extend(cmd, { "-f", check.format })
  -- end

  return vim.fn.jobstart(cmd, {
    cwd = cwd,
    pty = true, -- TODO: Vary this based on output format?
    stdout_buffered = true,
    stderr_buffered = true,

    -- `:h on_stdout`
    on_stdout = function(_chan_id, data, _name)
      if data then
        vim.list_extend(buf.stdout, data)
      end
    end,

    -- `:h on_stderr`
    on_stderr = function(_chan_id, data, _name)
      if data then
        vim.list_extend(buf.stderr, data)
      end
    end,

    -- `:h on_exit`
    on_exit = function(_job_id, _exit_code, _ev)
    end,
  })
end


---@param check Check
---@param path string
---@return CheckOutput
local function run_check(check, path)
  ---@type OutputBuf
  local output = {
    stdout = {},
    stderr = {},
  }

  local job = emmylua_check(check, path, output)
  if job <= 0 then
    return {
      output = "failed to run emmylua_check",
      code = EXIT.FAILED_TO_RUN_EMMYLUA_CHECK,
    }
  end

  local JOB = {
    TIMEOUT = -1,
    INTERRUPTED = -2,
    INVALID = -3,
  }

  local code = vim.fn.jobwait({ job }, TIMEOUT_MS)[1] ---@as integer
  if code == JOB.TIMEOUT then
    return {
      output = "timeout",
      code = EXIT.TIMEOUT,
    }
  end
  if code == JOB.INTERRUPTED then
    return {
      output = "interrupted",
      code = EXIT.INTERRUPTED,
    }
  end
  if code == JOB.INVALID then
    return {
      output = "invalid job id",
      code = EXIT.FAILURE,
    }
  end

  -- TODO: Return stderr too?
  return {
    output = table.concat(output.stdout, "\n"),
    code = code,
  }
end

-- local function usage()
--   local keys = vim.tbl_keys(Checks)
--   table.sort(keys)
--   print(table.concat(keys, "\n"))
-- end

-- MAIN ------------------------------------------------------------------------

-- TODO: Handle -l/--list AND/OR -h/--help
local name = arg[1] or "config"

local check = Checks[name]
if not check then
  io.stderr:write("invalid check name: " .. name .. "\n")
  io.stderr:flush()
  os.exit(EXIT.FAILURE)
end

local FD, PATH = generate_emmyrc_json()

local function cleanup()
  pcall(vim.uv.fs_close, FD)
  pcall(vim.uv.fs_unlink, PATH)
end

local ok, result = xpcall(function() return run_check(Checks[name], PATH) end, debug.traceback)
cleanup()
if not ok then
  error("something went very wrong: \n\n" .. result --[[@as string]])
end

io.stdout:write(result.output)
io.stdout:flush()

os.exit(result.code)
