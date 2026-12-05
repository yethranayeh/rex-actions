# rex-actions

Custom actions for [Rex](https://www.superlogical.com/rex) that I use day to day. Each one lives in its own folder, works on its own, and has a README with its requirements and options.

| Action | What it does |
| --- | --- |
| [Agent Warmup](agent_warmup/) | Sends a short prompt to Claude Code, Codex and OpenCode at once to trigger usage window timing |

## Install an action

1. Copy the action's folder to your your Rex configuration file: `~/.config/rex/init.lua`.
2. Add a `require` line for it to `init.lua`, like `require("agent_warmup")`.
3. Run `rex config reload`.

The action then appears in the command palette on every device connected to that Rex server, which means you can trigger them from the iOS app too!

## License

MIT
