-- Sends a short prompt to several agent clients at once, so each one's usage window starts now.
-- Runs where the Rex server runs, with the clients signed in there.

local prompt = "hi"

-- Each client's one-shot command, pinned to a small model so a warmup costs little.
-- Without a model flag, a client uses its own default, which can be its most expensive model.
local clients = {
  {
    name = "Claude Code",
    model = "haiku",
    -- --tools takes a list, so it goes before other flags to keep it from taking the prompt
    argv = function(model)
      return { "claude", "--tools", "", "--model", model, "--no-session-persistence", "-p", prompt }
    end,
  },
  {
    name = "Codex",
    model = "gpt-6-luna",
    argv = function(model)
      return {
        "codex", "exec", "--skip-git-repo-check", "--ephemeral", "--sandbox", "read-only",
        "-m", model, "-c", 'model_reasoning_effort="low"', prompt,
      }
    end,
  },
  {
    name = "OpenCode",
    model = "opencode-go/deepseek-v4.1-flash",
    argv = function(model)
      return { "opencode", "run", "--archived", "-m", model, prompt }
    end,
  },
}

-- Rex stops an action after 30 seconds, so the action stops waiting a little before that.
-- A client that is still busy then keeps running in the background.
local wait_budget_seconds = 25
-- A client still running after this long is stopped, such as one waiting for a sign-in.
local client_timeout_seconds = 120
local shell_timeout_seconds = 10
local reply_preview_length = 80
-- Printed around the shell's environment so that output from its startup files is skipped
local environment_marker = "__agent_warmup_environment__"

-- The login shell's PATH, looked up once per server start
local shell_path

-- A Rex server started by the desktop app has a minimal PATH, so read the one the login shell sets up.
local function login_shell_path()
  local shell = os.getenv("SHELL")
  if shell == nil or shell == "" then
    return nil
  end

  local script = "echo " .. environment_marker .. "; env; echo " .. environment_marker
  local result = rex.exec({ shell, "-i", "-l", "-c", script }, { stdin = "", timeout = shell_timeout_seconds })
  if result == nil or not result.ok then
    return nil
  end

  local environment = result.stdout:match(environment_marker .. "\n(.-)" .. environment_marker)
  if environment == nil then
    return nil
  end

  return ("\n" .. environment):match("\nPATH=([^\n]*)")
end

-- Matches terminal color and cursor codes, which clients print around their errors
local terminal_code_pattern = "\27%[[%d;]*%a"

local function last_line(text)
  local line = ""
  text = text:gsub(terminal_code_pattern, "")
  for candidate in text:gmatch("[^\r\n]+") do
    if candidate:match("%S") then
      line = candidate
    end
  end

  line = line:match("^%s*(.-)%s*$")
  if #line > reply_preview_length then
    return line:sub(1, reply_preview_length) .. "..."
  end

  return line
end

local function start_all()
  local env = {}
  if shell_path ~= nil then
    env.PATH = shell_path
  end

  local started = {}
  for _, client in ipairs(clients) do
    local handle, start_error = rex.exec.start(client.argv(client.model), {
      cwd = os.getenv("HOME"),
      env = env,
      stdin = "",
      timeout = client_timeout_seconds,
      detach = true,
    })
    started[#started + 1] = { client = client, handle = handle, error = start_error }
  end

  return started
end

local function report(entry, deadline)
  local name = entry.client.name .. " (" .. entry.client.model .. ")"
  if entry.handle == nil then
    return { client = name, status = "did not start", detail = tostring(entry.error) }
  end

  local remaining = math.max(deadline - os.time(), 0)
  local result = entry.handle:wait(remaining)
  if result == nil then
    return { client = name, status = "still running", detail = "Left running in the background." }
  end

  if result.ok then
    return { client = name, status = "ok", detail = last_line(result.stdout) }
  end

  local reason = last_line(result.stderr)
  if reason == "" then
    reason = last_line(result.stdout)
  end
  if result.timed_out then
    reason = "Timed out. " .. reason
  end

  return { client = name, status = "failed", detail = reason }
end

local function show(results, fired_at)
  local items = {}
  for index, result in ipairs(results) do
    items[#items + 1] = {
      id = tostring(index),
      title = result.client .. ": " .. result.status,
      subtitle = result.detail,
      icon = "terminal",
    }
  end

  rex.ui.pick{ title = "Agent warmup sent at " .. fired_at, items = items }
end

rex.action{
  name = "agent_warmup",
  title = "Agent Warmup: Start Usage Windows",
  description = "Sends a short prompt to Claude Code, Codex and OpenCode so their usage windows start now.",
  keywords = "claude codex opencode usage limit window",
  run = function(ctx, args)
    local deadline = os.time() + wait_budget_seconds
    local fired_at = os.date("%H:%M")

    if shell_path == nil then
      shell_path = login_shell_path()
    end

    local started = start_all()
    local results = {}
    for _, entry in ipairs(started) do
      results[#results + 1] = report(entry, deadline)
    end

    -- Show the results only to a person who ran it from the palette or a key binding
    local run_by_hand = ctx.origin == "palette" or ctx.origin == "key"
    if run_by_hand then
      show(results, fired_at)
    end

    return { fired_at = fired_at, results = results }
  end,
}
