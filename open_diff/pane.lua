-- Helpers for the Open Diff actions: a pane's working directory and its git branch.

local terminal = "com.superlogical.terminal"

-- Returns a pane's working directory as a plain path, or nil and a reason.
-- The shell reports it as an OSC 7 file:// URL. A shell without that
-- integration, or a pane running a program directly, reports nothing, so it
-- falls back to the foreground process's directory, then the nearest
-- ancestor's.
local function directory(ctx)
  if not ctx.block_id then
    return nil, "no source pane"
  end
  local target = { session_id = ctx.session_id, block_id = ctx.block_id }

  local status = rex.block.call(terminal, "pwd", target)
  local url = status and status.pwd or ""
  local path = url:match("^file://[^/]*(/.*)$") or url
  path = path:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end)
  if path ~= "" then
    return path
  end

  local process, err = rex.block.call(terminal, "process", target)
  if not process then
    return nil, err
  end
  if process.foreground and process.foreground.cwd then
    return process.foreground.cwd
  end
  for _, ancestor in ipairs(process.ancestors or {}) do
    if ancestor.cwd then
      return ancestor.cwd
    end
  end
  return nil, "could not find the pane's working directory"
end

-- Returns the checked-out branch of dir, its short commit when HEAD is
-- detached, or "" outside a repository.
local function branch(dir)
  -- Runs git in dir and returns its first line of output, or "" on failure.
  local function git(...)
    local result = rex.exec{ "git", "-C", dir, ... }
    if not (result and result.ok) then
      return ""
    end
    return (result.stdout:match("[^\n]*"))
  end
  local name = git("rev-parse", "--abbrev-ref", "HEAD")
  if name == "HEAD" then
    name = git("rev-parse", "--short", "HEAD")
  end
  return name
end

return { directory = directory, branch = branch }
