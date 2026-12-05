# Agent Warmup

A [Rex](https://www.superlogical.com/rex) action that sends a short "hi" to Claude Code, Codex and OpenCode at the same time, so each one's usage window starts now.

Agent subscriptions count usage in windows of a few hours that start with your first message. If you send that message early, the window resets sooner, and you get a fresh one while you are still working. With this action, you can do that from your phone: open the Rex command palette, run **Agent Warmup**, and see what each client answered.

<p>
  <img src="images/ios-palette.webp" alt="Agent Warmup found by searching the Rex command palette on iOS" width="260">
  <img src="images/ios-results.webp" alt="Agent Warmup results on iOS, with Claude Code, Codex and OpenCode all ok" width="260">
</p>

<img src="images/mac-results.webp" alt="Agent Warmup results on a Mac, showing each client's model and reply" width="520">

## What it does not do

- **It does not add usage.** It only moves when your window starts. Weekly limits still apply.
- **It starts one window per account.** The window belongs to your account, not to the machine, so running it on two machines signed in to the same account starts the same window.
- **It needs the Rex server to be awake.** The prompts run on the machine where the Rex server runs. If that machine is asleep, nothing is sent.

## Requirements

- Rex with custom actions and `rex.exec`
- `claude`, `codex` and `opencode` installed and signed in on the machine that runs the Rex server. They are looked up on the server's PATH and then on your login shell's PATH.

## Install

1. Copy the `agent_warmup` folder beside your Rex configuration file, `~/.config/rex/init.lua`.
2. Add this line to `init.lua`:

   ```lua
   require("agent_warmup")
   ```

3. Reload the configuration:

   ```sh
   rex config reload
   ```

## Use

- **From your phone or your Mac:** open the command palette and run **Agent Warmup: Start Usage Windows**. When the clients have answered, the palette lists each one with its status and its reply.
- **From a terminal:**

  ```sh
  rex do agent_warmup
  ```

  It prints the time it fired and each client's result as JSON.

Each client ends up with one of these statuses:

| Status | Meaning |
| --- | --- |
| `ok` | The client answered. Its window has started. |
| `failed` | The client exited with an error, such as when it is signed out. The detail shows the last line it printed. |
| `still running` | The client had not answered after 25 seconds. It keeps running in the background for up to two minutes. |
| `did not start` | The command was not found. |

The 25 seconds keep the action inside the 30 seconds Rex allows an action.

## Choose clients and models

The `clients` table at the top of `init.lua` holds each client's model and command. Add, remove or change entries there, then run `rex config reload`.

Each client is pinned to a small model, because without a model flag a client uses its own default, which is often its most expensive model:

| Client | Model | Also |
| --- | --- | --- |
| Claude Code | `haiku` | No tools, session not saved |
| Codex | `gpt-6-luna`, low reasoning effort | Read-only sandbox, session not saved |
| OpenCode | `opencode-go/deepseek-v4.1-flash` | Session archived, so it stays out of your session list |

The palette shows each client's model next to its name, so you can see what each warmup used.

Codex bills each model at its own rate. GPT-6 Luna is the cheapest Codex model on the [Codex rate card](https://developers.openai.com/codex/pricing) at the time of writing. Change a model to one your plan includes. Whether a message to a small model starts the same window as your usual model is up to each provider.

