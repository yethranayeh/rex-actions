# Open Diff

Two [Rex](https://www.superlogical.com/rex) actions that open the focused pane's repository in [hunk](https://hunk.dev/), a terminal diff viewer. Both find the repository from the directory the pane is in, and hunk refreshes as files change.

| Action | Title | Opens |
| --- | --- | --- |
| `open_diff` | Open Diff | Unstaged changes and new files, in a split beside the pane |
| `open_diff_main` | Open Diff vs Main | Everything since the merge base with `main`, committed or not, in a new tab named after the branch, such as `my-branch->main` |

Open Diff vs Main compares against `origin/main` when it exists, since a local `main` often lags behind, and against `main` otherwise.

## Requirements

- `git`
- `hunk`, on the PATH of the Rex server. Install it with `brew install hunk`.

## Install

1. Copy the `open_diff` folder beside your Rex configuration file, `~/.config/rex/init.lua`.
2. Add this line to `init.lua`:

   ```lua
   require("open_diff")
   ```

3. Optionally, bind a key:

   ```lua
   rex.bind("shift+cmd+d", "open_diff")
   ```

4. Reload the configuration:

   ```sh
   rex config reload
   ```

## Use

Focus a pane inside a repository, then press your key or run **Open Diff** or **Open Diff vs Main** from the command palette.

The pane's directory comes from the shell's directory reports. Without shell integration, or with a program running in the pane, it falls back to the directory of the program in the foreground.
