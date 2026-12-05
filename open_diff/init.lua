-- Open Diff actions: review the focused pane's repository in hunk.
-- Inspired by an Open Diff action a Rex maintainer showed in the Rex Discord.

local pane = require("open_diff.pane")
local shell = "com.superlogical.terminal.shell"

-- Returns the tab title for a diff of dir, such as "my-branch->main". A
-- detached HEAD shows its short commit, and a directory outside a repository
-- shows just "diff".
local function diff_title(dir)
  local branch = pane.branch(dir)
  if branch == "" then
    return "diff"
  end
  return branch .. "->main"
end

-- Changes not yet staged, plus untracked files, refreshed as files change.
local function unstaged_block(dir)
  return rex.layout.block{
    flavor = shell,
    options = { cwd = dir, command = { "hunk", "diff", "--watch" } },
  }
end

-- Everything since the merge base with main, committed or not. It compares
-- against origin/main, which a local main often lags, and uses main when
-- there is no origin/main.
local function since_main_block(dir)
  return rex.layout.block{
    flavor = shell,
    options = {
      cwd = dir,
      command = { "sh", "-c", [[
        ref=main
        git rev-parse --verify -q origin/main >/dev/null && ref=origin/main
        base=$(git merge-base "$ref" HEAD 2>/dev/null) || base=$ref
        exec hunk diff --watch "$base"]] },
    },
  }
end

local function source_directory(ctx)
  local dir, err = pane.directory(ctx)
  if not dir then
    error("Open Diff: " .. tostring(err), 0)
  end
  return dir
end

rex.action{
  name = "open_diff", title = "Open Diff", category = "Diff",
  description = "Unstaged changes and new files, in a split beside the pane.",
  run = function(ctx)
    local dir = source_directory(ctx)
    local result, err = rex.session.new_split{
      anchor_block_id = ctx.block_id,
      direction = "horizontal", side = "after", focus = true,
      layout = unstaged_block(dir),
    }
    if err ~= nil then error(err, 0) end
    return result
  end,
}

rex.action{
  name = "open_diff_main", title = "Open Diff vs Main", category = "Diff",
  description = "Everything since the merge base with main, in a new tab.",
  run = function(ctx)
    local dir = source_directory(ctx)
    local result, err = rex.session.new_window{
      window_label = diff_title(dir), focus = true,
      layout = since_main_block(dir),
    }
    if err ~= nil then error(err, 0) end
    return result
  end,
}
