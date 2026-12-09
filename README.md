# rex-plugins

Extensions for the [Rex](https://www.superlogical.com/rex) terminal.

| Name | Kind | What it does |
| --- | --- | --- |
| [memo](#memo) | Rex Lua module | Select terminal text, press one key, write a note: the quote and the note are typed into the focused pane's input. |
| [rex-agent](#rex-agent) | Agent skill | Your coding agent hands a task to another one (Codex, Antigravity `agy`, Claude Code) in a visible Rex pane, waits for it, and reads the answer. |

## memo

Select text anywhere in a terminal, press `Option+M`, then type a note or pick
one. The selection and the note go into the focused pane's input as:

```
> the selected text
> (one quoted line per selected line)
your note
```

The text is typed, not pasted, so Claude Code keeps it editable instead of
folding it into `[Pasted text #1]`. Lines are joined with Option+Enter, which
adds a line without submitting. Nothing is sent until you press Enter.

### Install

1. Copy `rex/memo.lua` into your Rex config directory (`~/.config/rex/` on macOS
   and Linux).
2. Add this line to `~/.config/rex/init.lua`:

   ```lua
   require("memo")
   ```
3. Reload: `rex config reload`.
4. Turn on **Copy on Select** in Rex's settings, so selecting text copies it.
   Without it, copy with `Cmd+C` before pressing `Option+M`.

### Change it

Edit the top of `memo.lua`:

- `KEY`: the key binding (`alt+m`).
- `VERDICTS`: the notes offered in the list. The UI strings are Japanese.

macOS only: it reads the clipboard with `pbpaste`.

## rex-agent

A skill for Claude Code, Codex, or Antigravity.
Ask your agent something like "have codex review this diff" while it runs in a
Rex pane. It opens the other agent in a pane to its right, sends the prompt, and
waits until the agent reports it is done, then reads the agent's screen. You
can watch the agent and type into its pane at any time.

Completion comes from the [Program Status Protocol](https://www.superlogical.com/rex/docs/build/program-status)
that the agents report to Rex. Codex, `agy`, and Claude Code report it. When an
agent waits for you (a permission, a question, a sign-in, folder trust), the
skill stops and tells you instead of answering for you.

### Install

Copy `skills/rex-agent` into your agent's skills directory, for example:

```sh
cp -R skills/rex-agent ~/.claude/skills/   # Claude Code
cp -R skills/rex-agent ~/.agents/skills/   # Codex
```

Requires `rex`, `jq`, and the agent CLIs you want to call.

### Use it directly

```sh
R=~/.claude/skills/rex-agent/rex-agent   # where you installed it
$R run codex --cwd "$PWD" -- "Review the diff in this repo for bugs."
$R send BLOCK -- "Follow-up prompt"
$R wait BLOCK
$R read BLOCK --lines 200
$R close BLOCK
```

It must run inside a Rex pane (`REX_BLOCK` set). See
[`SKILL.md`](skills/rex-agent/SKILL.md) for the output format.
