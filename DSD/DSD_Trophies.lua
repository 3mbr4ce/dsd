-- DSD: Deal Some Death - trophies (4.1.0): a collection to gather, like achievements.
-- Trophies come in sets: Set 1 is the 14 trophies from 4.0, later versions add new sets. Every trophy says whether
-- your fights from before count ("old fights count") or whether it starts at zero on a day (a season). Older sets
-- can still be earned. What you have earned stays earned, with the date; a cup moves to whoever is best right now,
-- but your collection remembers that you held it. Friends' progress comes from their synced fights, so nothing new
-- is sent between friends.
--
-- A trophy: { id, set, group = "cup" | "goal" | "fun", title, desc, how, old = true | false,
--   value = function(who) -> number (cup) or cur, goal (goal), fmt = "pts" (optional), holder = function() (optional) }
local ADDON, DSD = ...
local Core, Stats = DSD.Core, DSD.Stats
local L = function(...) return DSD.L(...) end

local Tr = {}
DSD.Trophies = Tr

-- Set 2 starts at zero on 1 January 2027 (00:00 UTC), the same moment for every friend
Tr.SET2_FROM = 1798761600

Tr.SETS = {
  { n = 1, name = "Set 1", sub = "The first trophies, from DSD 4.0" },
  { n = 2, name = "Set 2: Winter", sub = "New in DSD 4.1", from = Tr.SET2_FROM },
}

local function P(who) return Stats.person(who) end
local function list(who) local p = P(who) return p and p.list or {} end

local function zonesWithKills(who)
  local p, n = P(who), 0
  for _, z in pairs(p and p.zones or {}) do if z.k > 0 then n = n + 1 end end
  return n
end

local function classesKilled(who)
  local t, n, seen = {}, 0, 0
  for _, r in ipairs(list(who)) do if r.kind == "K" and r.fc then t[r.fc] = (t[r.fc] or 0) + 1 end end
  for _, k in pairs(t) do seen = seen + 1 if k >= 10 then n = n + 1 end end
  return n, math.max(8, seen)
end

-- Set 2 helpers
local function nightKills(who)
  local n = 0
  for _, r in ipairs(list(who)) do
    if r.kind == "K" and r.t then
      local h = tonumber(date("%H", r.t)) or 12
      if h < 5 then n = n + 1 end
    end
  end
  return n
end

local function bestChainSince(who, from)
  local best = 0
  for _, r in ipairs(list(who)) do
    if r.kind == "K" and (r.t or 0) >= from then
      local c = Stats.info(r).chain or 1
      if c > best then best = c end
    end
  end
  return best
end

local WHEEL = { "red", "orange", "yellow", "green" }
local function colourWheelSince(who, from)
  local days, best = {}, 0
  for _, r in ipairs(list(who)) do
    if r.kind == "K" and (r.t or 0) >= from then
      local col = Stats.info(r).color
      if col then
        local d = Core.dayKey(r.t)
        days[d] = days[d] or {}
        days[d][col] = true
      end
    end
  end
  for _, set in pairs(days) do
    local n = 0
    for _, c in ipairs(WHEEL) do if set[c] then n = n + 1 end end
    if n > best then best = n end
  end
  return best
end

local function nemesesBeatenSince(who, from)
  local n = 0
  for _, r in ipairs(list(who)) do
    if r.kind == "K" and (r.t or 0) >= from and Stats.info(r).revenge then n = n + 1 end
  end
  return n
end

Tr.LIST = {
  -- Set 1: cups (one holder at a time)
  { id = "king", set = 1, group = "cup", title = "King of the week", desc = "Most points this week", fmt = "pts", old = true,
    how = "Whoever has the most points this week holds it. A new round starts every Monday.",
    value = function(w) return Stats.summary(w, "week").pts end },
  { id = "immortal", set = 1, group = "cup", title = "The Immortal", desc = "Longest streak", old = true,
    how = "The longest kill streak without dying.",
    value = function(w) return math.max(DSDDB.best[w] or 0, Stats.summary(w, "all").best) end },
  { id = "landlord", set = 1, group = "cup", title = "Landlord", desc = "Most zones held", old = true,
    how = "Hold the most zones on the Friends map: in a zone, the one with the most kills and assists holds it.",
    value = function(w) return Stats.zonesHeld("all")[w] or 0 end },
  { id = "earlybird", set = 1, group = "cup", title = "Early Bird", desc = "Most first bloods", old = true,
    how = "The first kill of the day in your group is first blood. Most first bloods holds it.",
    value = function(w) return Stats.firstBloods(w) end },
  { id = "teamplayer", set = 1, group = "cup", title = "Team Player", desc = "Most assists", old = true,
    how = "The most assists: you helped and someone else got the kill.",
    value = function(w) return Stats.summary(w, "all").a end },
  -- Set 1: goals (yours once you reach them)
  { id = "goliath", set = 1, group = "goal", title = "Goliath Slayer", desc = "Kill 10 enemies 5+ levels above you", old = true,
    how = "Kill enemies who are at least 5 levels above you.",
    value = function(w) local p = P(w) return p and p.goliath or 0, 10 end },
  { id = "revenge", set = 1, group = "goal", title = "Sweet Revenge", desc = "Kill your nemesis", old = true,
    how = "Your nemesis is an enemy who killed you 5 times or more. Kill them once.",
    value = function(w) local p = P(w) return math.min(1, p and p.revenge or 0), 1 end },
  { id = "globetrotter", set = 1, group = "goal", title = "Globetrotter", desc = "Kills in 20 different zones", old = true,
    how = "Get at least one kill in 20 different zones.",
    value = function(w) return zonesWithKills(w), 20 end },
  { id = "classenemy", set = 1, group = "goal", title = "Class Enemy", desc = "Kill every class 10 times", old = true,
    how = "Kill each enemy class at least 10 times.",
    value = function(w) return classesKilled(w) end },
  { id = "liberator", set = 1, group = "goal", title = "Liberator", desc = "Win back 5 zones", old = true,
    how = "Win back a zone you were losing: take the challenges on the Map tab.",
    value = function(w) local p = P(w) return p and p.liberated or 0, 5 end },
  { id = "thousand", set = 1, group = "goal", title = "Thousand Slayer", desc = "1000 kills", old = true,
    how = "Get 1000 kills, all time.",
    value = function(w) local p = P(w) return p and p.lifetimeKills or 0, 1000 end },
  -- Set 1: just for fun
  { id = "flight", set = 1, group = "fun", kind = "goal", title = "Flight Student", desc = "Die 10 times by falling", old = true,
    how = "Fall to your death 10 times. Falling never counts as a death in your numbers.",
    value = function(w) local c = DSDDB.chars[w] or {} return c.falls or 0, 10 end },
  { id = "fodder", set = 1, group = "fun", kind = "cup", title = "Cannon Fodder", desc = "Most deaths this week", old = true,
    how = "Whoever died most this week holds it. Not a trophy anyone wants.",
    value = function(w) return Stats.summary(w, "week").d end },
  { id = "gnome", set = 1, group = "fun", kind = "cup", title = "Trampled by a Gnome", desc = "Killed by someone 10+ levels below you", old = true,
    how = "The last one of you who was killed by an enemy 10 or more levels below them holds it.",
    value = function(w) local p = P(w) return (p and p.trampled) and 1 or 0 end,
    holder = function()
      local last
      for _, w in ipairs(Stats.people()) do
        local p = P(w)
        if p and p.trampled and (not last or (p.trampled.t or 0) > (last.r.t or 0)) then last = { who = w, r = p.trampled } end
      end
      return last and { who = last.who, v = 1, t = last.r.t } or nil
    end },
  -- Set 2: Winter (4.1.0)
  { id = "killmachine", set = 2, group = "goal", title = "Kill Machine", desc = "2000 kills", old = true,
    how = "Get 2000 kills, all time.",
    value = function(w) local p = P(w) return p and p.lifetimeKills or 0, 2000 end },
  { id = "nightowl", set = 2, group = "goal", title = "Night Owl", desc = "25 kills between midnight and 5 am", old = true,
    how = "Get 25 kills between 0:00 and 5:00 at night (your own clock).",
    value = function(w) return nightKills(w), 25 end },
  { id = "hattrick", set = 2, group = "goal", title = "Hat Trick", desc = "Three kills in one chain", old = false,
    how = "Get three kills, each within 18 seconds of the one before.",
    value = function(w) return math.min(3, bestChainSince(w, Tr.SET2_FROM)), 3 end },
  { id = "colourwheel", set = 2, group = "goal", title = "Colour Wheel", desc = "A kill of every colour in one day", old = false,
    how = "On one day, kill an enemy of each colour: red, orange, yellow and green (by their level against yours).",
    value = function(w) return colourWheelSince(w, Tr.SET2_FROM), 4 end },
  { id = "grudge", set = 2, group = "goal", title = "Old Grudge", desc = "Kill your nemesis 5 times", old = false,
    how = "Kill an enemy who killed you 5 times or more. Five times.",
    value = function(w) return math.min(5, nemesesBeatenSince(w, Tr.SET2_FROM)), 5 end },
}

Tr.BY_ID = {}
for _, t in ipairs(Tr.LIST) do Tr.BY_ID[t.id] = t end

-- cup or goal (the fun ones say which they are)
function Tr.kind(t) return t.kind or (t.group == "fun" and "goal" or t.group) end

function Tr.fmt(t, v)
  if v == nil then return "-" end
  if t.fmt == "pts" then return Stats.ptsText(v) end
  return tostring(math.floor(v + 0.5))
end

function Tr.db()
  DSDDB.trophies = type(DSDDB.trophies) == "table" and DSDDB.trophies or {}
  local d = DSDDB.trophies
  d.earned = type(d.earned) == "table" and d.earned or {}   -- [who] = { [id] = time earned, 0 = before 4.1.0 }
  d.held = type(d.held) == "table" and d.held or {}         -- [id] = { [who] = { first = t, last = t } } (cups)
  d.seen = type(d.seen) == "table" and d.seen or {}         -- [id] = true once its card was shown (no "New" badge)
  if not d.init then
    -- the trophies from 4.0 are not new to anyone
    for _, t in ipairs(Tr.LIST) do if t.set == 1 then d.seen[t.id] = true end end
    d.init = true
  end
  return d
end

-- who holds a cup right now: { who, v }
function Tr.holder(t)
  if t.holder then return t.holder() end
  local best
  for _, who in ipairs(Stats.people()) do
    local v = t.value(who)
    if v and v > 0 and (not best or v > best.v) then best = { who = who, v = v } end
  end
  return best
end

-- one person's state on a trophy:
-- { cur, goal, done (goal reached / holds the cup now), earned (time, 0 = before 4.1.0, nil = not yet), held (cups) }
function Tr.state(t, who, holder)
  local d = Tr.db()
  local st = { earned = (d.earned[who] or {})[t.id] }
  if Tr.kind(t) == "cup" then
    st.cur = t.value(who) or 0
    holder = holder or Tr.holder(t)
    st.holder = holder
    st.done = holder ~= nil and holder.who == who
    st.held = (d.held[t.id] or {})[who]
  else
    local cur, goal = t.value(who)
    st.goal = goal or 1
    st.cur = math.min(cur or 0, st.goal)
    st.done = (cur or 0) >= st.goal
  end
  st.have = st.done or st.earned ~= nil
  return st
end

-- the collection of one person: { have, total, sets = { [n] = { have, total } } }
function Tr.count(who)
  local out = { have = 0, total = 0, sets = {} }
  for _, t in ipairs(Tr.LIST) do
    local s = out.sets[t.set] or { have = 0, total = 0 }
    out.sets[t.set] = s
    local st = Tr.state(t, who)
    out.total, s.total = out.total + 1, s.total + 1
    if st.have then out.have, s.have = out.have + 1, s.have + 1 end
  end
  return out
end

function Tr.isNew(t) return not Tr.db().seen[t.id] end
function Tr.newCount()
  local n = 0
  for _, t in ipairs(Tr.LIST) do if Tr.isNew(t) then n = n + 1 end end
  return n
end
function Tr.markSeen() local d = Tr.db() for _, t in ipairs(Tr.LIST) do d.seen[t.id] = true end end

-- what you still need, in words
function Tr.missing(t, who)
  local st = Tr.state(t, who)
  if Tr.kind(t) == "cup" then
    local h = st.holder
    if not h then return L("Nobody holds it yet. One fight that counts and it is yours.") end
    if h.who == who then
      -- the next best
      local nb
      for _, w in ipairs(Stats.people()) do
        if w ~= who then local v = t.value(w) or 0 if v > 0 and (not nb or v > nb.v) then nb = { who = w, v = v } end end
      end
      if nb then return L("You hold it. Next best: %s with %s.", nb.who, Tr.fmt(t, nb.v)) end
      return L("You hold it.")
    end
    if t.holder then return L("Held by %s.", h.who) end
    return L("%s holds it with %s. You have %s: %s behind.", h.who, Tr.fmt(t, h.v), Tr.fmt(t, st.cur), Tr.fmt(t, h.v - st.cur))
  end
  if st.done or st.earned then return L("Done") end
  return L("%s of %s. %s more to go.", Tr.fmt(t, st.cur), Tr.fmt(t, st.goal), Tr.fmt(t, st.goal - st.cur))
end

function Tr.countsText(t)
  if t.old then return L("Your fights from before count.") end
  local s = Tr.SETS[t.set]
  return L("Starts at zero: counts fights from %s on.", date("%d.%m.%Y", s and s.from or Tr.SET2_FROM))
end

----------------------------------------------------------------------------------------------------
-- Keeping score: earned dates, cup holders, the popup. Runs a moment after the numbers change.
----------------------------------------------------------------------------------------------------

function Tr.check(silent)
  if not DSDDB or not Stats.people then return {} end
  if DSD.Demo and DSD.Demo.swapped then return {} end    -- the demo's made-up fights earn nothing
  local d = Tr.db()
  local first = not d.ready
  local now = time()
  local me = Core.me()
  local fresh = {}
  for _, t in ipairs(Tr.LIST) do
    local cup = Tr.kind(t) == "cup"
    local holder = cup and Tr.holder(t) or nil
    if cup and holder and holder.who then
      d.held[t.id] = d.held[t.id] or {}
      local h = d.held[t.id][holder.who] or { first = now }
      h.last = now
      d.held[t.id][holder.who] = h
    end
    for _, who in ipairs(Stats.people()) do
      d.earned[who] = d.earned[who] or {}
      if not d.earned[who][t.id] then
        local st = Tr.state(t, who, holder)
        if st.done then
          d.earned[who][t.id] = first and 0 or now
          if who == me and not first then fresh[#fresh + 1] = t end
        end
      end
    end
  end
  d.ready = true
  if not silent then for _, t in ipairs(fresh) do Tr.waiting[#Tr.waiting + 1] = t end Tr.flush() end
  return fresh
end

-- trophy popups wait until a fight is over (no kill for 20 seconds), so they never hold up the kill calls
Tr.waiting = {}
local flushing = false
function Tr.flush()
  if #Tr.waiting == 0 or flushing then return end
  local last = Core.run and Core.run.lastKillAt
  local busy = last and GetTime and (GetTime() - last) < 20
  if busy then
    flushing = true
    local again = function() flushing = false Tr.flush() end
    if C_Timer and C_Timer.After then C_Timer.After(5, again) else flushing = false end
    return
  end
  local list = Tr.waiting
  Tr.waiting = {}
  for _, t in ipairs(list) do Tr.announce(t) end
end

function Tr.announce(t)
  if Core.S().trophyPopups == false then return end
  local A = DSD.Announce
  if A and A.enqueue then
    A.enqueue({ title = L("Trophy earned!"), sub = L(t.title), count = L(t.desc), tier = 3, noFx = false })
  end
  if DSD.UI and DSD.UI.say then DSD.UI.say(L("Trophy earned: %s", L(t.title))) end
end

local pending = false
function Tr.schedule()
  if pending then return end
  pending = true
  local run = function() pending = false pcall(Tr.check) end
  if C_Timer and C_Timer.After then C_Timer.After(2, run) else run() end
end

function Tr.init()
  Tr.db()
  Core.onChange(function() Tr.schedule() end)
  Tr.schedule()
end
