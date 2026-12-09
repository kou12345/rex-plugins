---
name: rex-agent
description: Hand a task to another coding agent (Codex, Antigravity `agy`, Claude Code) running in a visible Rex pane beside this one, wait for it to finish, and read its answer. Use when the user asks to have codex / agy / claude / another agent do, review, or answer something, or to get a second agent's opinion, while working in a Rex terminal (REX_BLOCK is set). Not for background CLI calls the user can't watch.
---

# rex-agent

The `rex-agent` script in this skill's directory opens the agent in a pane to the right of
yours. The user can watch it and type into it. The script sends the prompt,
waits for the agent's own status report (working → done), and prints the result.

## Commands

```sh
R=<this skill's directory>/rex-agent
$R run codex --cwd "$PWD" -- "Review the diff in this repo for bugs. Reply with a list."
$R send BLOCK -- "Follow-up prompt"     # same agent, same conversation
$R wait BLOCK                           # keep waiting after a timeout or after the user unblocks it
$R read BLOCK --lines 200               # read more of its screen
$R close BLOCK                          # close its pane when done
```

- AGENT: `codex`, `agy`, `claude`, or any command line.
- `--cwd DIR`: where the agent starts. Use the repository the task is about.
- `--for 9m` (default): how long to wait. If your shell tool has a time limit
  (Claude Code's Bash stops at 10 minutes), run long tasks in the background,
  or use a shorter `--for` and call `wait BLOCK` again on `timeout`.
- `--lines N` (default 80): how much of the agent's screen to print.

## Output

1. A JSON status line: `state` is one of
   - `done`: finished. `msg`, if present, is the agent's own one-line summary.
   - `blocked`: it waits for the user (permission, question, sign-in, folder
     trust). Tell the user what it asks, and after they answer in its pane, run
     `wait BLOCK`. Don't answer permission prompts on the user's behalf.
   - `error`, `exited`: it failed or quit.
   - `not_started`, `not_ready`: the prompt didn't reach a working agent. Show
     the user the screen and ask them to check the pane.
   - `timeout`: still working. Run `wait BLOCK` again.
2. `block: <id>`: keep it for `send`, `wait`, `read`, `close`.
3. The last lines of the agent's screen. The answer is above the input box;
   read more with `read` when it is cut off.

## Notes

- Write the prompt so the other agent has everything it needs: it does not see
  this conversation.
- Leave the pane open after `done` unless the user is finished with it; they may
  want to keep talking to that agent.
