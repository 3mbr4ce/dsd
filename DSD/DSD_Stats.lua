-- DSD: Deal Some Death - numbers for the 4.0.0 window: points, periods (today, week, month, all time), zones and who
-- holds them, win-back challenges, milestones, the leaderboard, trophies and classes.
--
-- Everything is worked out from the records every friend already shares (DSD_Sync), so every friend sees the same
-- numbers: points, zones and trophies need no messages of their own. Fights from before 4.0.0 count too: they keep
-- their zone by name (no spot on the map), and with no level of yours stored they count as full kills.
local ADDON, DSD = ...
local Core = DSD.Core

local Stats = {}
DSD.Stats = Stats

----------------------------------------------------------------------------------------------------
-- Levels: grey (far below you), yellow or higher, David vs Goliath, low-level fail
----------------------------------------------------------------------------------------------------

-- the highest level that is grey to a player of level l (the game's own rule of thumb from the classic era)
function Stats.greyLevel(l)
  if l <= 5 then return 0 end
  if l <= 39 then return l - math.floor(l / 10) - 5 end
  if l <= 59 then return l - math.floor(l / 5) - 1 end
  return l - 9
end

-- a kill of an enemy far below your level (no full point). Unknown levels are never grey.
function Stats.isGrey(foeLevel, myLevel)
  foeLevel, myLevel = tonumber(foeLevel), tonumber(myLevel)
  if not foeLevel or not myLevel or foeLevel <= 0 then return false end
  return foeLevel <= Stats.greyLevel(myLevel)
end

-- yellow or higher: two levels below you or more (bonus points count only against these)
function Stats.isYellow(foeLevel, myLevel)
  foeLevel, myLevel = tonumber(foeLevel), tonumber(myLevel)
  if not foeLevel or not myLevel then return false end
  return foeLevel <= 0 or foeLevel >= myLevel - 2         -- level "??" is a skull: far above you
end

function Stats.isGoliath(foeLevel, myLevel)
  foeLevel, myLevel = tonumber(foeLevel), tonumber(myLevel)
  if not foeLevel or not myLevel then return false end
  return foeLevel <= 0 or foeLevel >= myLevel + 5
end

function Stats.isLowFail(foeLevel, myLevel)
  foeLevel, myLevel = tonumber(foeLevel), tonumber(myLevel)
  if not foeLevel or not myLevel or foeLevel <= 0 then return false end
  return foeLevel <= myLevel - 10
end

Stats.NEMESIS_AT = 5           -- an enemy who killed you this often is your nemesis
Stats.GREY_POINTS_A_DAY = 3    -- at most this many points a day from grey kills (after the multiplier)

-- 4.0.1 points: the enemy's level colour, as the game shows it next to their name
--   red 5+ levels above you (or "??"), orange 3-4 above, yellow 2 below to 2 above, green below that, grey far below
Stats.COLOR_POINTS = { red = 3, orange = 2, yellow = 1, green = 0.5, grey = 0.25 }
Stats.CHAIN = 18               -- seconds: a kill this soon after the one before joins the multi-kill chain
Stats.NEMESIS_BONUS = 2        -- extra points for killing your nemesis, after the multiplier

-- the multiplier for a chain of n kills: double x1.5, triple x2, four or more x3
function Stats.multiplier(n)
  if n >= 4 then return 3 elseif n == 3 then return 2 elseif n == 2 then return 1.5 end
  return 1
end

-- an enemy's level colour seen from your level; nil when a level is unknown (fights from before 4.0.0)
function Stats.conColor(foeLevel, myLevel)
  foeLevel, myLevel = tonumber(foeLevel), tonumber(myLevel)
  if not myLevel or not foeLevel then return nil end
  if foeLevel <= 0 or foeLevel >= myLevel + 5 then return "red" end
  if foeLevel >= myLevel + 3 then return "orange" end
  if foeLevel >= myLevel - 2 then return "yellow" end
  if Stats.isGrey(foeLevel, myLevel) then return "grey" end
  return "green"
end

-- points as text: whole numbers plain, else up to two decimals (1.5, 0.25)
function Stats.ptsText(v)
  v = tonumber(v) or 0
  if math.abs(v - math.floor(v + 0.5)) < 0.001 then return tostring(math.floor(v + 0.5)) end
  return (string.format("%.2f", v):gsub("0$", ""))
end

----------------------------------------------------------------------------------------------------
-- Periods
----------------------------------------------------------------------------------------------------

Stats.PERIODS = { "today", "week", "month", "all" }

local function midnight(t)
  local d = date("*t", t)
  return time({ year = d.year, month = d.month, day = d.day, hour = 0, min = 0, sec = 0 })
end

-- when a period starts: today at midnight, this Monday, the 1st of this month, or 0
function Stats.since(period, now)
  now = now or time()
  if period == "today" then return midnight(now) end
  if period == "week" then
    local d = date("*t", now)
    local back = (d.wday + 5) % 7                     -- days since Monday (wday: Sunday = 1)
    return midnight(now) - back * 86400
  end
  if period == "month" then
    local d = date("*t", now)
    return time({ year = d.year, month = d.month, day = 1, hour = 0, min = 0, sec = 0 })
  end
  return 0
end

function Stats.weekKey(now) return date("%Y-%m-%d", Stats.since("week", now)) end

----------------------------------------------------------------------------------------------------
-- Zones: the honeycomb's zones (DSD_HexData) and which one a fight belongs to
----------------------------------------------------------------------------------------------------

local zoneSet, zoneById, byName = nil, {}, nil
local zoneOfMap = {}

local function hexZones()
  if not zoneSet then
    zoneSet = {}
    for _, z in ipairs(DSD.Hex and DSD.Hex.zones or {}) do zoneSet[z[1]] = true zoneById[z[1]] = z end
  end
  return zoneSet
end

local function mapInfo(id)
  if not (C_Map and C_Map.GetMapInfo) then return nil end
  local ok, info = pcall(C_Map.GetMapInfo, id)
  return ok and type(info) == "table" and info or nil
end

-- the honeycomb zone a map lies in: itself, or the zone above it (a town, a cave)
function Stats.zoneOfMap(m)
  if type(m) ~= "number" then return nil end
  if zoneOfMap[m] ~= nil then return zoneOfMap[m] or nil end
  local set, id = hexZones(), m
  for _ = 1, 10 do
    if not id or id <= 0 then break end
    if set[id] then zoneOfMap[m] = id return id end
    local info = mapInfo(id)
    id = info and info.parentMapID
  end
  zoneOfMap[m] = false
  return nil
end

local function buildNames()
  byName = {}
  hexZones()
  for _, z in ipairs(DSD.Hex and DSD.Hex.zones or {}) do
    local info = mapInfo(z[1])
    if info and info.name then byName[info.name] = z[1] end
    byName[z[2]] = byName[z[2]] or z[1]
    local de = DSD.DE and DSD.DE[z[2]]
    if de then byName[de] = byName[de] or z[1] end
  end
end

local zidCache = setmetatable({}, { __mode = "k" })
-- the zone id of a record: by its spot, else by its zone's name; nil off the honeycomb (cities, instances)
function Stats.zoneOf(r)
  local c = zidCache[r]
  if c ~= nil then return c or nil end
  local z = Stats.zoneOfMap(r.m)
  if not z and type(r.z) == "string" then
    if not byName then buildNames() end
    z = byName[r.z]
  end
  zidCache[r] = z or false
  return z
end

function Stats.zoneName(id)
  hexZones()
  local info = mapInfo(id)
  if info and info.name then return info.name end
  local z = zoneById[id]
  return z and DSD.L(z[2]) or ("?")
end

function Stats.zoneIds()
  hexZones()
  local out = {}
  for _, z in ipairs(DSD.Hex and DSD.Hex.zones or {}) do out[#out + 1] = z[1] end
  return out
end

-- the name of a record's zone as shown: the honeycomb's name in your language, else the name it was saved with
function Stats.recordZone(r)
  local id = Stats.zoneOf(r)
  if id then return Stats.zoneName(id) end
  return r.z or "?"
end

----------------------------------------------------------------------------------------------------
-- The big pass: every character's records in time order, once per change. Per record: points, grey, nemesis at the
-- time; per character: totals, deaths by enemy, liberated zones.
----------------------------------------------------------------------------------------------------

local cacheVer, dataVer = -1, 0
local DATA
Core.onChange(function() dataVer = dataVer + 1 end)
function Stats.invalidate() dataVer = dataVer + 1 end   -- demo mode swapped the tables

local function sorted(list)
  table.sort(list, function(a, b)
    if (a.t or 0) ~= (b.t or 0) then return (a.t or 0) < (b.t or 0) end
    return a.id < b.id
  end)
  return list
end

-- the goal of a win-back challenge: kills in a row in that zone without dying
function Stats.challengeGoal(k, d) return math.max(3, math.min(10, d - k + 1)) end

local function pass()
  local byWho = {}
  for _, r in pairs(DSDDB.records) do
    if Core.live(r) and r.who and (r.kind == "K" or r.kind == "D" or r.kind == "A") then
      byWho[r.who] = byWho[r.who] or {}
      table.insert(byWho[r.who], r)
    end
  end
  local D = { rec = {}, who = {} }
  for who, list in pairs(byWho) do
    sorted(list)
    local P = { list = list, deathsBy = {}, killsOf = {}, greyPts = {}, liberated = 0, libZones = {},
      zones = {}, challenge = {}, revenge = 0, goliath = 0, trampled = nil, lifetimeKills = 0 }
    local chains, chain, lastKill = {}, nil, nil
    D.who[who] = P
    for _, r in ipairs(list) do
      local x = { pts = 0 }
      D.rec[r.id] = x
      local zid = Stats.zoneOf(r)
      local Z = zid and P.zones[zid]
      if zid and not Z then Z = { k = 0, a = 0, d = 0 } P.zones[zid] = Z end
      if r.kind == "D" then
        chain = nil                                -- a death ends the multi-kill chain
        if r.foe then P.deathsBy[r.foe] = (P.deathsBy[r.foe] or 0) + 1 x.nemesis = P.deathsBy[r.foe] end
        if Stats.isLowFail(r.fl, r.ml) then x.lowfail = true P.trampled = r end
        if Z then Z.d = Z.d + 1 end
        -- every open challenge loses its run; a zone where you now lose badly gets one
        for _, c in pairs(P.challenge) do c.run = 0 end
        if Z and zid then
          local c = P.challenge[zid]
          local base = P.libZones[zid]
          local fresh = not base or Z.d >= base + 5
          if not c and fresh and Z.d >= 5 and Z.k / math.max(1, Z.d) < 0.8 then
            P.challenge[zid] = { goal = Stats.challengeGoal(Z.k, Z.d), run = 0, since = r.t }
          end
        end
      elseif r.kind == "K" then
        P.lifetimeKills = P.lifetimeKills + 1
        x.lifetime = P.lifetimeKills
        -- the kill's colour points; fights from before 4.0.0 (no level of yours saved) stay at a flat 1 point
        local color = r.ml and (Stats.conColor(r.fl, r.ml) or "yellow") or nil
        x.color = color
        x.grey = color == "grey" or nil
        x.base = color and Stats.COLOR_POINTS[color] or 1
        x.day = Core.dayKey(r.t)
        if color and color ~= "grey" and Stats.isYellow(r.fl, r.ml)
            and r.foe and (P.deathsBy[r.foe] or 0) >= Stats.NEMESIS_AT then x.revenge = true end
        -- the multi-kill chain: each kill within 18 s of the one before
        if not (chain and lastKill and (r.t or 0) - (lastKill.t or 0) <= Stats.CHAIN) then
          chain = {}
          chains[#chains + 1] = chain
        end
        chain[#chain + 1] = x
        lastKill = r
        if r.foe and (P.deathsBy[r.foe] or 0) >= Stats.NEMESIS_AT then P.revenge = P.revenge + 1 end
        if Stats.isGoliath(r.fl, r.ml) then P.goliath = P.goliath + 1 x.goliath = true end
        if r.foe then P.killsOf[r.foe] = (P.killsOf[r.foe] or 0) + 1 end
        if Z then
          Z.k = Z.k + 1
          local c = P.challenge[zid]
          if c then
            c.run = c.run + 1
            if c.run >= c.goal then
              P.challenge[zid] = nil
              P.liberated = P.liberated + 1
              P.libZones[zid] = Z.d
              x.liberated = zid
            end
          end
        end
      elseif r.kind == "A" then
        if Z then Z.a = Z.a + 1 end
      end
    end
    -- points: the colour points of a chain added up and multiplied once, grey points capped a day, nemesis on top
    for _, c in ipairs(chains) do
      local m = Stats.multiplier(#c)
      for _, x in ipairs(c) do
        x.mult, x.chain = m, #c
        local p = x.base * m
        if x.grey then
          local used = P.greyPts[x.day] or 0
          p = math.max(0, math.min(p, Stats.GREY_POINTS_A_DAY - used))
          P.greyPts[x.day] = used + p
        end
        if x.revenge then p = p + Stats.NEMESIS_BONUS end
        x.pts = p
      end
    end
  end
  return D
end

function Stats.data()
  if cacheVer ~= dataVer or not DATA then
    DATA = pass()
    cacheVer = dataVer
  end
  return DATA
end

-- what the pass found out about one record (points, grey, nemesis count, liberated zone)
function Stats.info(r) return Stats.data().rec[r.id] or {} end
function Stats.person(who) return Stats.data().who[who] end

----------------------------------------------------------------------------------------------------
-- Totals
----------------------------------------------------------------------------------------------------

-- a character's K / D / A, points, best streak and rumbles in a period
function Stats.summary(who, period, now)
  local since = Stats.since(period or "all", now)
  local s = { k = 0, d = 0, a = 0, pts = 0, best = 0, rumbles = 0, days = {} }
  local P = Stats.person(who)
  if not P then return s end
  local data = Stats.data()
  for _, r in ipairs(P.list) do
    if (r.t or 0) >= since then
      if r.kind == "K" then
        s.k = s.k + 1
        s.pts = s.pts + ((data.rec[r.id] or {}).pts or 0)
        if (r.st or 0) > s.best then s.best = r.st end
        local day = Core.dayKey(r.t)
        s.days[day] = (s.days[day] or 0) + 1
      elseif r.kind == "D" then s.d = s.d + 1
      elseif r.kind == "A" then s.a = s.a + 1 end
      if r.rumble then s.rumbles = s.rumbles + 1 end
    end
  end
  return s
end

function Stats.kd(s) return (s.k or 0) / math.max(1, s.d or 0) end
function Stats.kdText(s) if (s.d or 0) == 0 and (s.k or 0) == 0 then return "-" end return string.format("%.2f", Stats.kd(s)) end

-- the people on the boards: you (this character), your other characters, your friends
function Stats.people()
  local me = Core.me()
  local out, seen = { me }, { [me] = true }
  for _, a in ipairs(Core.alts()) do if not seen[a] then out[#out + 1] = a seen[a] = true end end
  for _, f in ipairs(Core.friendList()) do if not seen[f.name] then out[#out + 1] = f.name seen[f.name] = true end end
  return out
end

-- the next lifetime goal: the next full hundred
function Stats.nextGoal(who)
  local P = Stats.person(who)
  local k = P and P.lifetimeKills or 0
  return k, (math.floor(k / 100) + 1) * 100
end

-- who killed them most, and who they killed most
function Stats.rivals(who)
  local P = Stats.person(who)
  local function top(t, field)
    local best
    for name, n in pairs(t or {}) do
      if not best or n > best.n or (n == best.n and name < best.name) then best = { name = name, n = n } end
    end
    if best then
      for _, r in ipairs(P.list) do
        if r.foe == best.name and r.fc then best.c = r.fc break end
      end
    end
    return best
  end
  if not P then return nil, nil end
  return top(P.deathsBy), top(P.killsOf)
end

-- the zone with the most kills
function Stats.bestZone(who)
  local P = Stats.person(who)
  local best
  for id, z in pairs(P and P.zones or {}) do
    if z.k > 0 and (not best or z.k > best.k or (z.k == best.k and id < best.id)) then best = { id = id, k = z.k } end
  end
  return best and best.id
end

----------------------------------------------------------------------------------------------------
-- The map
----------------------------------------------------------------------------------------------------

-- your zones in a period: [zone id] = { k, a, d, list = records }
function Stats.zones(who, period)
  local since = Stats.since(period or "all")
  local out = {}
  local P = Stats.person(who)
  if not P then return out end
  for _, r in ipairs(P.list) do
    if (r.t or 0) >= since then
      local id = Stats.zoneOf(r)
      if id then
        local z = out[id] or { k = 0, a = 0, d = 0, list = {} }
        out[id] = z
        if r.kind == "K" then z.k = z.k + 1 elseif r.kind == "A" then z.a = z.a + 1 else z.d = z.d + 1 end
        z.list[#z.list + 1] = r
      end
    end
  end
  return out
end

-- won / even / lost: kills and assists against deaths
function Stats.outcome(z)
  local w = (z.k or 0) + (z.a or 0) - (z.d or 0)
  if w > 0 then return "win" elseif w < 0 then return "lose" end
  return "even"
end

-- who holds each zone among you and your friends: the most kills and assists; a tie is contested.
-- [zone id] = { who = name or false (tied), n = their kills and assists, by = { [name] = n } }
function Stats.holders(period)
  local out = {}
  for _, who in ipairs(Stats.people()) do
    for id, z in pairs(Stats.zones(who, period)) do
      local n = z.k + z.a
      if n > 0 then
        local h = out[id] or { by = {}, n = 0 }
        out[id] = h
        h.by[who] = n
        if n > h.n then h.n, h.who = n, who elseif n == h.n then h.who = false end
      end
    end
  end
  return out
end

-- how many zones each person holds (all time)
function Stats.zonesHeld(period)
  local out = {}
  for _, h in pairs(Stats.holders(period)) do if h.who then out[h.who] = (out[h.who] or 0) + 1 end end
  return out
end

-- open win-back challenges: { { zone, goal, run } }, worst first
function Stats.challenges(who)
  local P = Stats.person(who)
  local out = {}
  for id, c in pairs(P and P.challenge or {}) do out[#out + 1] = { zone = id, goal = c.goal, run = c.run } end
  table.sort(out, function(a, b) return (a.goal - a.run) < (b.goal - b.run) or ((a.goal - a.run) == (b.goal - b.run) and a.zone < b.zone) end)
  return out
end

----------------------------------------------------------------------------------------------------
-- Milestones (the new voice lines): kills today, kills in a row, kills ever
----------------------------------------------------------------------------------------------------

function Stats.todayKills(who)
  local since, n = Stats.since("today"), 0
  local P = Stats.person(who)
  for _, r in ipairs(P and P.list or {}) do if r.kind == "K" and (r.t or 0) >= since then n = n + 1 end end
  return n
end

-- the milestones this kill reached: { lifetime = 100 ..., streak = 5 ..., session = 5 ... } (nil where none)
function Stats.milestones(lifetime, streak, today)
  local m = {}
  if lifetime and lifetime > 0 and lifetime % 100 == 0 then m.lifetime = math.min(lifetime, 1000) end
  if streak and streak > 0 and streak % 5 == 0 then m.streak = math.min(streak, 50) end
  if today and today > 0 and today % 5 == 0 then m.session = math.min(today, 50) end
  return m
end

----------------------------------------------------------------------------------------------------
-- Highlights (Home): first blood, longest streak, biggest fight, best day
----------------------------------------------------------------------------------------------------

function Stats.highlights(period)
  local since = Stats.since(period)
  local out = {}
  local people = {}
  for _, p in ipairs(Stats.people()) do people[p] = true end
  local streak, fight, days
  days = {}
  for _, r in pairs(DSDDB.records) do
    if Core.live(r) and people[r.who] and (r.t or 0) >= since then
      if r.kind == "K" then
        if not streak or (r.st or 1) > (streak.st or 1) then streak = r end
        local key = r.who .. "|" .. Core.dayKey(r.t)
        days[key] = (days[key] or 0) + 1
      end
      if r.rumble and r.kind ~= "A" then
        local size = 1 + #(r.allies or {}) + math.max(#(r.enemies or {}), 1)
        if not fight or size > fight.size then fight = { r = r, size = size } end
      end
    end
  end
  if period == "today" then
    local fb = Core.firstBlood(Core.today())
    if fb then out[#out + 1] = { "First blood", fb.who, date("%H:%M", fb.t), at = true } end
  else
    local best
    for key, n in pairs(days) do
      if not best or n > best.n then best = { who = key:match("^(.-)|"), n = n } end
    end
    if best then out[#out + 1] = { "Best day", best.who, DSD.L("%d kills", best.n) } end
  end
  if streak then table.insert(out, period == "today" and 2 or 1, { "Longest streak", streak.who, DSD.L("%d kills", streak.st or 1) }) end
  if fight then
    local r = fight.r
    out[#out + 1] = { "Biggest fight", r.who, string.format("%d vs %d", 1 + #(r.allies or {}), math.max(#(r.enemies or {}), 1)) }
  end
  return out
end

----------------------------------------------------------------------------------------------------
-- Leaderboard: points this week, best of the week, the weekly challenge, the bounty
----------------------------------------------------------------------------------------------------

function Stats.weekBoard()
  local out = {}
  for _, who in ipairs(Stats.people()) do
    local s = Stats.summary(who, "week")
    out[#out + 1] = { who = who, pts = s.pts, s = s }
  end
  table.sort(out, function(a, b) if a.pts ~= b.pts then return a.pts > b.pts end return a.who < b.who end)
  return out
end

-- everyone by points since they started (the Leaderboard's All time)
function Stats.allTimeBoard()
  local out = {}
  for _, who in ipairs(Stats.people()) do
    local s = Stats.summary(who, "all")
    out[#out + 1] = { who = who, pts = s.pts, s = s }
  end
  table.sort(out, function(a, b) if a.pts ~= b.pts then return a.pts > b.pts end return a.who < b.who end)
  return out
end

-- best of the week: longest streak, best K/D (3 kills or more), most assists, most deaths
function Stats.weekBest()
  local best = {}
  local function take(key, who, v, text)
    if v and v > 0 and (not best[key] or v > best[key].v) then best[key] = { who = who, v = v, text = text } end
  end
  for _, row in ipairs(Stats.weekBoard()) do
    local s = row.s
    take("streak", row.who, s.best, DSD.L("%d kills", s.best))
    if s.k >= 3 then take("kd", row.who, Stats.kd(s), string.format("%.2f", Stats.kd(s))) end
    take("assists", row.who, s.a, tostring(s.a))
    take("deaths", row.who, s.d, tostring(s.d))
  end
  return best
end

-- the group's challenge of the week, the same for everyone (picked by the week's date)
Stats.WEEKLY = {
  { "Win a fight in three different zones.", 3, function(recs) local z, n = {}, 0
      for _, r in ipairs(recs) do local id = r.kind == "K" and Stats.zoneOf(r) if id and not z[id] then z[id] = true n = n + 1 end end
      return n end },
  { "Get 30 kills together this week.", 30, function(recs) local n = 0
      for _, r in ipairs(recs) do if r.kind == "K" then n = n + 1 end end return n end },
  { "Kill 5 enemies who are 5+ levels above you.", 5, function(recs) local n = 0
      for _, r in ipairs(recs) do if r.kind == "K" and Stats.isGoliath(r.fl, r.ml) then n = n + 1 end end return n end },
  { "Get 10 assists together this week.", 10, function(recs) local n = 0
      for _, r in ipairs(recs) do if r.kind == "A" then n = n + 1 end end return n end },
  { "Reach a kill streak of 5.", 5, function(recs) local n = 0
      for _, r in ipairs(recs) do if r.kind == "K" and (r.st or 0) > n then n = r.st end end return math.min(n, 5) end },
  { "Kill six different classes.", 6, function(recs) local c, n = {}, 0
      for _, r in ipairs(recs) do if r.kind == "K" and r.fc and not c[r.fc] then c[r.fc] = true n = n + 1 end end return n end },
}

local function groupWeek()
  local since, people, out = Stats.since("week"), {}, {}
  for _, p in ipairs(Stats.people()) do people[p] = true end
  for _, r in pairs(DSDDB.records) do
    if Core.live(r) and people[r.who] and (r.t or 0) >= since then out[#out + 1] = r end
  end
  return sorted(out)
end

function Stats.weekly(now)
  local n = math.floor(Stats.since("week", now) / (7 * 86400))
  local w = Stats.WEEKLY[(n % #Stats.WEEKLY) + 1]
  local cur = w[3](groupWeek())
  return { text = w[1], goal = w[2], cur = math.min(cur, w[2]) }
end

-- the bounty: the enemy who killed your group most this week (3 times or more), and whether someone got them since
function Stats.bounty()
  local recs = groupWeek()
  local deaths, firstAt = {}, {}
  for _, r in ipairs(recs) do
    if r.kind == "D" and r.foe then
      deaths[r.foe] = (deaths[r.foe] or 0) + 1
      if deaths[r.foe] == 3 then firstAt[r.foe] = r.t end
      if not firstAt[r.foe .. "#c"] then firstAt[r.foe .. "#c"] = r.fc end
    end
  end
  local best
  for foe, n in pairs(deaths) do
    if n >= 3 and (not best or n > best.n or (n == best.n and foe < best.foe)) then best = { foe = foe, n = n, c = firstAt[foe .. "#c"] } end
  end
  if not best then return nil end
  for _, r in ipairs(recs) do
    if r.kind == "K" and r.foe == best.foe and (r.t or 0) >= (firstAt[best.foe] or 0) then best.claimedBy = r.who break end
  end
  return best
end

----------------------------------------------------------------------------------------------------
-- Trophies. Cups: one holder, until a friend does better. Forever: yours once you reach the goal.
-- Just for fun: not everybody wants these. Add a row to a list to add a trophy.
----------------------------------------------------------------------------------------------------

local function leader(fn)
  local best
  for _, who in ipairs(Stats.people()) do
    local v = fn(who)
    if v and v > 0 and (not best or v > best.v) then best = { who = who, v = v } end
  end
  return best
end

function Stats.firstBloods(who)
  local n = 0
  local P = Stats.person(who)
  local seenDay = {}
  for _, r in ipairs(P and P.list or {}) do
    if r.kind == "K" and r.t then
      local day = Core.dayKey(r.t)
      if not seenDay[day] then
        seenDay[day] = true
        local fb = Core.firstBlood(day)
        if fb and fb.who == who then n = n + 1 end
      end
    end
  end
  return n
end

Stats.CUPS = {
  { "King of the week", "Most points this week", function(w) return Stats.summary(w, "week").pts end },
  { "The Immortal", "Longest streak", function(w) return math.max(DSDDB.best[w] or 0, Stats.summary(w, "all").best) end },
  { "Landlord", "Most zones held", function(w) return Stats.zonesHeld("all")[w] or 0 end },
  { "Early Bird", "Most first bloods", function(w) return Stats.firstBloods(w) end },
  { "Team Player", "Most assists", function(w) return Stats.summary(w, "all").a end },
}

function Stats.cups()
  local out = {}
  for _, c in ipairs(Stats.CUPS) do out[#out + 1] = { title = c[1], desc = c[2], holder = leader(c[3]) } end
  return out
end

local function classesKilled(who)
  local P = Stats.person(who)
  local t, n = {}, 0
  for _, r in ipairs(P and P.list or {}) do if r.kind == "K" and r.fc then t[r.fc] = (t[r.fc] or 0) + 1 end end
  local seen = 0
  for _, k in pairs(t) do seen = seen + 1 if k >= 10 then n = n + 1 end end
  return n, math.max(8, seen)
end

local function zonesWithKills(who)
  local P, n = Stats.person(who), 0
  for _, z in pairs(P and P.zones or {}) do if z.k > 0 then n = n + 1 end end
  return n
end

-- { title, desc, function(who) -> current, goal }
Stats.FOREVER = {
  { "Goliath Slayer", "Kill 10 enemies 5+ levels above you", function(w) local P = Stats.person(w) return P and P.goliath or 0, 10 end },
  { "Sweet Revenge", "Kill your nemesis", function(w) local P = Stats.person(w) return math.min(1, P and P.revenge or 0), 1 end },
  { "Globetrotter", "Kills in 20 different zones", function(w) return zonesWithKills(w), 20 end },
  { "Class Enemy", "Kill every class 10 times", function(w) return classesKilled(w) end },
  { "Liberator", "Win back 5 zones", function(w) local P = Stats.person(w) return P and P.liberated or 0, 5 end },
  { "Thousand Slayer", "1000 kills", function(w) local P = Stats.person(w) return P and P.lifetimeKills or 0, 1000 end },
}

function Stats.forever(who)
  local out = {}
  for _, t in ipairs(Stats.FOREVER) do
    local cur, goal = t[3](who)
    out[#out + 1] = { title = t[1], desc = t[2], cur = math.min(cur or 0, goal), goal = goal, done = (cur or 0) >= goal }
  end
  return out
end

Stats.FUN = {
  { "Flight Student", "Die 10 times by falling", function(who)
      local c = DSDDB.chars[who] or {}
      local n = c.falls or 0
      if n >= 10 then return DSD.L("Done"), true end
      return DSD.L("%d of %d", n, 10)
    end },
  { "Cannon Fodder", "Most deaths this week", function()
      local b = leader(function(w) return Stats.summary(w, "week").d end)
      return b and b.who, false, b
    end },
  { "Trampled by a Gnome", "Killed by someone 10+ levels below you", function()
      local last
      for _, w in ipairs(Stats.people()) do
        local P = Stats.person(w)
        if P and P.trampled and (not last or (P.trampled.t or 0) > (last.t or 0)) then last = P.trampled end
      end
      return last and last.who, false
    end },
}

function Stats.fun(who)
  local out = {}
  for _, t in ipairs(Stats.FUN) do
    local text, done = t[3](who)
    out[#out + 1] = { title = t[1], desc = t[2], text = text, done = done }
  end
  return out
end

----------------------------------------------------------------------------------------------------
-- Classes: how a character does against each enemy class, all time
----------------------------------------------------------------------------------------------------

function Stats.classes(who)
  local P = Stats.person(who)
  local t = {}
  for _, r in ipairs(P and P.list or {}) do
    if r.fc and (r.kind == "K" or r.kind == "D") then
      local c = t[r.fc] or { class = r.fc, k = 0, d = 0 }
      t[r.fc] = c
      if r.kind == "K" then c.k = c.k + 1 else c.d = c.d + 1 end
    end
  end
  local out = {}
  for _, c in pairs(t) do out[#out + 1] = c end
  table.sort(out, function(a, b) if a.k ~= b.k then return a.k > b.k end return a.class < b.class end)
  return out
end
