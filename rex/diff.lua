-- diff: show the git changes of the focused pane's repository in a pane
-- beside it, redrawn whenever they change. The same key closes it.
-- Notes written with memo in the diff pane go to the pane it was opened from.

local M = {}

local KEY = "alt+d"
local LABEL = "diff"
local T = "com.superlogical.terminal"

local DIR = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
local STATE = DIR .. "/rex-diff.json"

-- $1 is the repository root. Changes are the working tree against HEAD,
-- plus untracked files shown as new files.
local VIEWER = [[
root="$1"
cd "$root" || exit 1
printf '\033]0;diff\007'
if command -v delta >/dev/null; then
  show() { delta --paging=never --line-numbers; }
else
  show() { cat; }
fi
changes() {
  git -c core.quotepath=off diff HEAD 2>/dev/null
  git ls-files --others --exclude-standard -z |
    xargs -0 -n 1 git diff --no-index -- /dev/null 2>/dev/null
}
last=""
while :; do
  now="$(changes)"
  if [ "$now" != "$last" ]; then
    last="$now"
    printf '\033[H\033[2J\033[3J'
    printf '\033[2m%s · %s · %s\033[0m\n\n' "${root##*/}" "$(git branch --show-current)" "$(date +%H:%M:%S)"
    if [ -z "$now" ]; then
      echo "No changes"
    else
      git -c core.quotepath=off diff --stat HEAD 2>/dev/null
      echo
      printf '%s\n' "$now" | show
    fi
  fi
  sleep 2
done
]]

local function load()
  local f = io.open(STATE)
  if not f then return {} end
  local s = rex.json.decode(f:read("*a")) or {}
  f:close()
  return s
end

local function save(s)
  rex.exec({ "mkdir", "-p", DIR })
  local f = assert(io.open(STATE, "w"))
  f:write(rex.json.encode(s))
  f:close()
end

local function live_blocks()
  local live = {}
  local r = rex.session.list_blocks{}
  for _, b in ipairs(r and r.blocks or {}) do live[b.block_id] = true end
  return live
end

local function notice(text)
  rex.ui.pick{ title = "diff", placeholder = text, items = {} }
end

-- The pane a diff pane was opened from, or nil when block is not a live diff pane.
function M.source_of(block)
  local entry = load()[block or ""]
  if entry and live_blocks()[entry.source] then return entry.source end
end

rex.action{
  name = "diff",
  title = "Diff: Toggle Changes Pane",
  description = "Show the git changes of the focused pane's repository beside it.",
  category = "Diff",
  keywords = "git diff changes review delta",
  run = function(ctx)
    local s = load()
    local live = live_blocks()
    for diff_block, entry in pairs(s) do
      if entry.session == ctx.session_id and not live[diff_block] then s[diff_block] = nil end
      if live[diff_block] and (diff_block == ctx.block_id or entry.source == ctx.block_id) then
        rex.call("block.close", { session_id = ctx.session_id, block_id = diff_block })
        s[diff_block] = nil
        save(s)
        return { diff = "closed" }
      end
    end

    local p = rex.block.call(T, "process", {})
    local cwd = p and ((p.foreground and p.foreground.cwd) or (p.child and p.child.cwd))
    if not cwd then return notice("このペインのフォルダが分かりません") end
    local r = rex.exec({ "git", "-C", cwd, "rev-parse", "--show-toplevel" })
    if not (r and r.ok) then return notice("git の repo ではありません: " .. cwd) end
    local root = (r.stdout:gsub("%s+$", ""))

    local split, err = rex.session.new_split{
      anchor_id = ctx.block_id,
      direction = "horizontal",
      side = "after",
      ratio = 0.5,
      layout = { block = {
        flavor = "com.superlogical.terminal.shell",
        label = LABEL,
        options = { command = { "/bin/sh", "-c", VIEWER, "rex-diff", root }, cwd = root },
      } },
    }
    if err then error("diff: " .. err) end
    rex.session.focus_block{ block_id = ctx.block_id }
    s[split.block_ids[1]] = { source = ctx.block_id, session = ctx.session_id }
    save(s)
    return { diff = "opened", root = root }
  end,
}

rex.bind(KEY, "diff")

return M
