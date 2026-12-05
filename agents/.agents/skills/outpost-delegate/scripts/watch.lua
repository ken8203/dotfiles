-- rex do --all watch.lua --args '{"owner": <label>, "timeout": <s>, "stall": <s>, "seen": {"<task>": "<key>"}}'
-- Prints the first new outcome of one coordinator's workers as one JSON line,
-- or exits 124 at the timeout. Its workers are the blocks in windows labelled
-- `owner`; a worker's session label is its task. `seen` holds the key of each
-- task's last printed outcome, so an outcome is printed once.
local T = "com.superlogical.terminal"
local owner = rex.args.owner
local seen = rex.args.seen or {}
local stall = tonumber(rex.args.stall) or 900
local timeout = tonumber(rex.args.timeout) or 0

-- block_id -> { task, idle (when the agent's turn ended), idle_key, reported }
local workers = {}

-- Seconds since the epoch of an RFC 3339 time such as 2026-12-05T13:30:29.58Z.
local utc_offset = os.time() - os.time(os.date("!*t"))
local function epoch(s)
  local y, mo, d, h, mi, se = s:match("^(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)")
  if not y then return os.time() end
  local t = os.time({ year = y, month = mo, day = d, hour = h, min = mi, sec = se, isdst = false })
  local sign, zh, zm = s:match("([+-])(%d%d):(%d%d)$")
  local zone = sign and (sign == "+" and 1 or -1) * (zh * 3600 + zm * 60) or 0
  return t + utc_offset - zone
end

local function report(w, status, key, extra)
  if seen[w.task] == key then return end
  local out = { task = w.task, status = status, key = key }
  for k, v in pairs(extra or {}) do out[k] = v end
  print(rex.json.encode(out))
  rex.stop(0)
end

-- The agent's own record, from Claude Code or Codex; delegate's is the task's.
local function on_record(w, id, r)
  if not r then return end
  if r.app == "delegate" and id == "task" then
    local status = r.state == "done" and (r.title == "partial" and "partial" or "done") or r.state
    if status == "done" or status == "partial" or status == "blocked" or status == "error" then
      w.reported = true
      report(w, status, "task:" .. r.updated_at, { msg = r.msg })
    end
  elseif r.app ~= "delegate" then
    if r.state == "blocked" then
      report(w, "permission", "agent:" .. r.updated_at, { kind = r.kind, msg = r.msg })
    elseif r.state == "done" or r.state == "idle" then
      w.idle, w.idle_key = epoch(r.updated_at), "stalled:" .. r.updated_at
    else
      w.idle, w.idle_key = nil, nil
    end
  end
end

-- Returns the worker for a block, looking it up the first time it is seen.
-- `delegate start` labels the window as it creates it, so a block that is not
-- a worker when first seen never becomes one.
local function worker(session_id, block_id)
  local w = workers[block_id]
  if w ~= nil then return w or nil end
  local view = rex.call("session.attach", { session_id = session_id }) and
    rex.call("session.view", { session_id = session_id })
  local blocks = rex.call("session.list_blocks", { session_id = session_id })
  if not (view and blocks) then return nil end
  workers[block_id] = false
  for _, b in ipairs(blocks.blocks) do
    if b.block_id == block_id then
      for _, win in ipairs(view.windows) do
        if win.window_id == b.window_id and win.label == owner then
          workers[block_id] = { task = view.label }
        end
      end
    end
  end
  return workers[block_id] or nil
end

local function scan(session_id)
  rex.call("session.attach", { session_id = session_id })
  local blocks = rex.call("session.list_blocks", { session_id = session_id })
  for _, b in ipairs(blocks and blocks.blocks or {}) do
    local w = worker(session_id, b.block_id)
    if w then
      local p = rex.block.call(T, "process", { session_id = session_id, block_id = b.block_id })
      if p and not p.child then
        report(w, "exited", "exited", { exit_code = p.last_exit and p.last_exit.exit_code })
      end
      local st = rex.block.call(T, "program_status", { session_id = session_id, block_id = b.block_id })
      for _, r in ipairs(st and st.records or {}) do
        on_record(w, r.id or "", r)
      end
    end
  end
end

rex.on("session_created", function(ctx)
  scan(ctx.session_id)
end)

rex.on("terminal.program_status_changed", function(ctx, ev)
  local w = worker(ctx.session_id, ctx.block_id)
  if w then on_record(w, ev.id or "", ev.record) end
end)

-- A follow-up round clears the task's record.
rex.on("terminal.program_status_removed", function(ctx, ev)
  local w = worker(ctx.session_id, ctx.block_id)
  for _, id in ipairs(w and ev.ids or {}) do
    if id == "task" then w.reported = false end
  end
end)

rex.on("terminal.child_exited", function(ctx, ev)
  local w = worker(ctx.session_id, ctx.block_id)
  if w then report(w, "exited", "exited", { exit_code = ev.exit_code }) end
end)

-- A turn that ends without a signal leaves the worker idle. It may still wake,
-- since a worker idles while its background shells run, such as a CI watch.
local start = os.time()
rex.every(15, function()
  local now = os.time()
  for _, w in pairs(workers) do
    if w and w.idle and not w.reported and now - w.idle >= stall then
      report(w, "stalled", w.idle_key)
    end
  end
  if timeout > 0 and now - start >= timeout then rex.stop(124) end
end)

for _, s in ipairs(assert(rex.call("session.list")).sessions) do
  scan(s.session_id)
end
