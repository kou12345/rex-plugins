-- Send a prompt to an agent's pane (optional), then wait until the agent
-- finishes, needs the user, or exits. Prints one line of JSON.
-- Args: block=<full block id> [prompt=<text>]
local T = "com.superlogical.terminal"
local B = rex.args.block
local prompt = rex.args.prompt
local seen_working = false

local function finish(state, rec)
  print(rex.json.encode({ state = state, kind = rec and rec.kind, msg = rec and rec.msg }))
  rex.stop(0)
end

local function handle(rec)
  if not rec then return end
  local s = rec.state
  if s == "working" then
    seen_working = true
  elseif s == "blocked" then
    finish("blocked", rec)
  elseif s == "done" or s == "error" then
    finish(s, rec)
  elseif s == "idle" and seen_working then
    finish("done", rec)
  end
end

rex.on("terminal.program_status_changed", function(ctx, ev)
  if ctx.block_id == B and (ev.id or "") == "" then handle(ev.record) end
end)

rex.on("terminal.child_exited", function(ctx, ev)
  if ctx.block_id == B then finish("exited", { msg = "exit code " .. tostring(ev.exit_code) }) end
end)

-- Runs after the handlers are listening, so no status change is missed.
rex.after(0, function()
  if prompt then
    local _, err = rex.call("block.event", {
      session_id = rex.session_id, block_id = B,
      event = { type = "paste", payload = { text = prompt } },
    })
    if err then error("rex-agent: paste failed: " .. err) end
    rex.sleep(0.5)
    rex.block.call(T, "write", { block_id = B, data = "\r" })
    rex.after(20, function()
      if not seen_working then finish("not_started", { msg = "the agent did not start working on the prompt" }) end
    end)
    return
  end
  local r = rex.block.call(T, "program_status", { block_id = B })
  for _, rec in ipairs(r and r.records or {}) do
    if (rec.id or "") == "" and rec.state ~= "idle" then handle(rec) end
  end
end)
