-- memo: select terminal text, press one key, and write a note on it.
-- The quote and the note are typed into the focused pane's input at once.
-- Selecting copies only with Rex's "Copy on Select" setting on.
-- In a diff pane, the note goes to the pane the diff was opened from.

local has_diff, diff = pcall(require, "diff")

local KEY = "alt+m"
local VERDICTS = { "yes", "no", "これを説明して", "よく分からない" }

local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

local function preview(s)
  local chars = {}
  for ch in s:gsub("%s+", " "):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    if #chars == 40 then return table.concat(chars) .. "…" end
    chars[#chars + 1] = ch
  end
  return table.concat(chars)
end

-- The Rex server runs without a locale, and pbpaste then emits Shift_JIS.
local function clipboard()
  local r = rex.exec({ "pbpaste" }, { env = { LANG = "en_US.UTF-8" } })
  return r and r.ok and trim(r.stdout or "") or ""
end

-- Typed, not pasted: Claude Code folds a paste into "[Pasted text #1]", which
-- can't be edited. Option+Enter (ESC CR) adds a line without submitting.
local NEWLINE = "\27\r"

local function format(quote, note)
  local lines = {}
  for line in (quote .. "\n"):gmatch("(.-)\r?\n") do lines[#lines + 1] = "> " .. line end
  lines[#lines + 1] = note
  return table.concat(lines, NEWLINE) .. NEWLINE .. NEWLINE
end

rex.action{
  name = "memo",
  title = "Memo: Note on Selection",
  description = "Write a note on the selected text and type both into the focused pane.",
  category = "Memo",
  keywords = "annotate note comment selection agent paste",
  run = function(ctx)
    local quote = clipboard()
    if quote == "" then
      rex.ui.pick{ title = "メモ", placeholder = "先にターミナルの文字を選択してください", items = {} }
      return
    end

    local items = {}
    for _, v in ipairs(VERDICTS) do
      items[#items + 1] = { id = v, icon = "tag" }
    end
    local picked = rex.ui.pick{
      title = "メモ",
      placeholder = "“" .. preview(quote) .. "” にメモ",
      items = items,
      allow_other = true,
    }
    if picked == nil then return end

    local note = trim(type(picked) == "table" and picked.text or picked)
    if note == "" then return end
    local target = has_diff and diff.source_of(ctx.block_id) or ctx.block_id
    local _, err = rex.block.call("com.superlogical.terminal", "write", {
      session_id = ctx.session_id,
      block_id = target,
      data = format(quote, note),
    })
    if err then error("memo: " .. err) end
    if target ~= ctx.block_id then rex.session.focus_block{ block_id = target } end
  end,
}

rex.bind(KEY, "memo")
