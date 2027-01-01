-- DSD: Deal Some Death - saved data, world PvP detection, fights (rumbles), streaks and multi-kills
--
-- Forever (Interface 16001) closes the combat log to addons. DSD counts what the client still hands over,
-- the same sources Grudgekeeper (vBaustad/Grudgekeeper, MIT) found to work in the open world:
--   PARTY_KILL          a killing blow by you, your pet or your group (attacker GUID, victim GUID)
--   UNIT_DIED           an enemy player died (someone outside your group may have landed the blow)
--   PLAYER_DEAD         you died; the death recap (C_DeathRecap) names who landed the blow
--   nameplates, target, mouseover    who was around: enemy players, and friendly players in combat
-- Battlegrounds, arenas and instances are ignored. No damage numbers: DSD only keeps K / D / A.
--
-- A record is one event of one character ("who"): K = killing blow, A = assist, D = died to an enemy player.
-- Its id is "<who>-<n>", n counting up per character, so friends can tell which records they are missing.
local ADDON, DSD = ...

local Core = {}
DSD.Core = Core

DSD.VERSION = "5.0.0"
DSD.TAGLINE = "Deal Some Death"

----------------------------------------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------------------------------------

-- Midnight-era clients can hand addons "secret" values; never compare or store those.
local function Secret(v)
  if not issecretvalue then return false end
  local ok, s = pcall(issecretvalue, v)
  return (not ok) or (s and true or false)
end
Core.Secret = Secret

local function Str(v)
  if type(v) == "string" and not Secret(v) and v ~= "" then return v end
  return nil
end
Core.Str = Str

local function Num(v)
  if Secret(v) then return nil end
  return tonumber(v)
end
Core.Num = Num

local function pack(...) return { n = select("#", ...), ... } end
local function call(fn, ...)
  if type(fn) ~= "function" then return nil end
  local r = pack(pcall(fn, ...))
  if not r[1] then return nil end
  return unpack(r, 2, r.n)
end
Core.call = call

-- Forever names every player "First Last", unique in the region, with no realm (Grudgekeeper's notes,
-- Core.lua, 2026-11-20). A client may still hand over "First-Realm" or read a surname as a realm
-- ("Unc-Shark"): a dash followed by a plain word is the surname, a dash followed by a realm-looking word goes.
local function looksLikeRealm(w)
  return w:find("%d") ~= nil or w:find("PvP", 1, true) ~= nil or w:find("PvE", 1, true) ~= nil
end

function Core.short(name)
  name = Str(name)
  if not name then return nil end
  local first, after = name:match("^(.-)%-([^%-]+)$")
  if first and first ~= "" then
    if not first:find(" ", 1, true) and not looksLikeRealm(after) then name = first .. " " .. after else name = first end
  end
  name = name:gsub("[~,|:;]", ""):gsub("^%s+", ""):gsub("%s+$", "")
  return name ~= "" and name or nil
end

-- "First Last" of a unit (UnitName gives the two apart on Forever)
function Core.unitName(unit)
  local first, surname = call(UnitName, unit)
  first = Str(first)
  if not first then return nil end
  surname = Str(surname)
  if surname and not looksLikeRealm(surname) and not first:find(" ", 1, true) then first = first .. " " .. surname end
  return Core.short(first)
end

function Core.me()
  local demo = DSD.Demo
  if demo and demo.swapped and demo.me then return demo.me end   -- demo mode: a made-up character is "you"
  return Core.unitName("player") or "?"
end

-- your current kill streak (the live one; the made-up one in demo mode)
function Core.myStreak()
  if DSD.Demo and DSD.Demo.swapped then return Core.currentStreaks()[Core.me()] or 0 end
  return Core.run.streak or 0
end

function Core.firstName(name) return name and name:match("^[^ ]+") or name end

----------------------------------------------------------------------------------------------------
-- Saved data
----------------------------------------------------------------------------------------------------

Core.DEFAULTS = {
  -- en | de: every text in DSD (the voices stay English); a first start follows the game's language
  lang = (GetLocale and GetLocale() == "deDE") and "de" or "en",
  look = "modern",          -- the window: modern | blizzard | grudge
  uiScale = 100,            -- window size in percent
  countBG = false,          -- also count fights in battlegrounds
  preset = "default",       -- kill calls: default | fbonly | off | custom
  calls = {},               -- [call id] = { v = voice on, p = popup on, s = "dsd" or a custom file "01" ... }
  voiceSet = "mixed",       -- classic (the old lines only) | new (the new lines only) | mixed (new lines win)
  mapView = "me",           -- the map opens with: me | friends
  mapColor = 1,             -- your colour on your friends' maps (DSD.MAP_COLORS)
  challenges = true,        -- win-back challenges on the map
  weekly = true,            -- the weekly group challenge
  bounty = true,            -- the bounty on the enemy who kills your group most
  showAll = false,          -- Settings: show a page for every single call
  skin = "modern",          -- (before 4.0.0) modern | classic (Blizzard) | grudge
  popupStyle = "fire",      -- fire (Grudgekeeper-like) | modern | classic
  popups = true,
  trophyPopups = true,      -- a popup when you earn a trophy (4.1.0)
  maximized = false,        -- the big window (4.1.0)
  popupScale = 100,
  popupDuration = 2.5,   -- seconds a popup stays on screen
  sound = true,
  voiceMode = "voices",     -- voices (the voice lines) | wow (the game's own sounds, no voice lines)
  volume = 100,             -- 0 / 25 / 50 / 75 / 100
  channel = "Master",
  customSounds = false,     -- play Media\Custom\<slot>.ogg / .mp3 instead of the built-in voice
  trackKills = true,
  trackAssists = true,
  trackDeaths = true,
  friendPopups = true,
  friendAnnouncer = true,  -- friends' kills play their real announcer lines (multi-kill, streak, kill line)
  friendSounds = true,      -- "an ally / an enemy has been slain" for friends' deaths and kills
  sync = true,
  deathCalls = "mixed",     -- death calls when you die in world PvP: male (death_01..10), female (death_f_..), mixed, off
  multiWindow = 18,
  minimap = true,
  minimapAngle = 200,
  bgOpacity = 100,
}

function Core.initDB()
  if type(DSDDB) ~= "table" then DSDDB = { v = 4 } end
  local db = DSDDB
  db.v = tonumber(db.v) or 1
  if type(db.settings) ~= "table" then db.settings = {} end
  if db.settings.deathVoice == false and db.settings.deathCalls == nil then db.settings.deathCalls = "off" end
  db.settings.deathVoice = nil
  for k, v in pairs(Core.DEFAULTS) do
    if db.settings[k] == nil then db.settings[k] = v end
  end
  db.friends = type(db.friends) == "table" and db.friends or {}  -- [lower name] = { name, added, online, lastSeen }
  db.records = type(db.records) == "table" and db.records or {}  -- [id] = record
  db.chars = type(db.chars) == "table" and db.chars or {}        -- [name] = { level, xp, xpMax, class, ... }
  db.seq = type(db.seq) == "table" and db.seq or {}              -- [my character] = last record number used
  db.best = type(db.best) == "table" and db.best or {}           -- [character] = best kill streak
  db.runs = type(db.runs) == "table" and db.runs or {}           -- [my character] = its live streak (kept over /reload)
  db.liberated = type(db.liberated) == "table" and db.liberated or {} -- [my character] = { [zone id] = { t, d } }
  -- 4.0.0: the window's look follows the old skin once; the window size and calls start fresh
  if db.v < 4 then
    local old = db.settings.skin
    if db.settings.look == "modern" and old == "classic" then db.settings.look = "blizzard" end
    if db.settings.look == "modern" and old == "grudge" then db.settings.look = "grudge" end
    if db.settings.deathCalls == "mixed" then db.settings.deathCalls = "mixed" end
    db.v = 4
  end
  if type(db.settings.calls) ~= "table" then db.settings.calls = {} end
  -- someone who used DSD before 4.0.0 does not need the first-start screen
  if db.welcomed and db.settings.setupDone == nil then db.settings.setupDone = true end
  return db
end

----------------------------------------------------------------------------------------------------
-- Your own characters. DSDDB is account-wide, so every character on this account that runs DSD shares the same
-- records, friends and stats: your alt sees your main (and its friends' kills) and the other way round, with
-- whatever the last played character saved. A character of yours is never a friend (that showed you twice).
----------------------------------------------------------------------------------------------------

function Core.isOwn(name)
  name = Core.short(name)
  if not name then return false end
  if name:lower() == Core.me():lower() then return true end
  local c = DSDDB.chars[name]
  return (c and c.mine) and true or false
end

-- your other characters on this account (they have logged in with DSD), by name
function Core.alts()
  local me, out = Core.me(), {}
  for name, c in pairs(DSDDB.chars) do
    if c.mine and name ~= me then out[#out + 1] = name end
  end
  table.sort(out)
  return out
end

-- drops friend entries that are your own characters (added before DSD knew they were yours)
function Core.cleanOwnFriends()
  local dropped = {}
  for key, f in pairs(DSDDB.friends) do
    if Core.isOwn(f.name) then DSDDB.friends[key] = nil dropped[#dropped + 1] = f.name end
  end
  return dropped
end

function Core.S() return DSDDB.settings end

----------------------------------------------------------------------------------------------------
-- Friends
----------------------------------------------------------------------------------------------------

function Core.friendList()
  local out = {}
  for _, f in pairs(DSDDB.friends) do out[#out + 1] = f end
  table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
  return out
end

-- a friend entry by "First Last", or by first name when the entry (or the name) has no surname yet
function Core.friend(name)
  name = Core.short(name)
  if not name then return nil end
  local f = DSDDB.friends[name:lower()]
  if f then return f end
  local first = Core.firstName(name):lower()
  for key, e in pairs(DSDDB.friends) do
    if (key == first) or (not name:find(" ", 1, true) and Core.firstName(key) == first) then
      if name:find(" ", 1, true) and key == first then  -- we only had the first name: now we know the surname
        DSDDB.friends[key] = nil
        e.name = name
        DSDDB.friends[name:lower()] = e
      end
      return e
    end
  end
  return nil
end

function Core.isFriend(name) return Core.friend(name) ~= nil end

-- returns ok, message. "First Last" is best; a first name alone works and is completed when they answer.
local DEMO_LOCK = "Demo mode is on. Switch it off in the settings to change your friends."

function Core.addFriend(name)
  if DSD.Demo and DSD.Demo.swapped then return false, DSD.L(DEMO_LOCK) end
  name = Core.short(name)
  if not name then return false, DSD.L("Type a character name (First Last).") end
  name = name:gsub("(%S)(%S*)", function(a, b) return a:upper() .. b:lower() end)
  if name:lower() == Core.me():lower() or name:lower() == Core.firstName(Core.me()):lower() then
    return false, DSD.L("That is you.")
  end
  if Core.isOwn(name) then
    return false, DSD.L("%s is one of your own characters. DSD already shares everything between your characters, so it shows up on its own.", name)
  end
  if Core.friend(name) then return false, DSD.L("%s is already on your list.", name) end
  DSDDB.friends[name:lower()] = { name = name, added = time() }
  if DSD.Sync then DSD.Sync.hello(name) end
  Core.changed()
  return true, DSD.L("%s added. DSD connects as soon as they are online with DSD.", name)
end

function Core.removeFriend(name)
  if DSD.Demo and DSD.Demo.swapped then return false, DSD.L(DEMO_LOCK) end
  name = Core.short(name)
  if name then DSDDB.friends[name:lower()] = nil end
  return true
end

----------------------------------------------------------------------------------------------------
-- Records and stats
----------------------------------------------------------------------------------------------------

local listeners = {}
function Core.onChange(fn) listeners[#listeners + 1] = fn end
function Core.changed() for _, fn in ipairs(listeners) do pcall(fn) end end

function Core.splitId(id)
  local who, n = tostring(id or ""):match("^(.-)%-(%d+)$")
  return who, tonumber(n)
end

-- the highest record number we hold, per character
function Core.maxSeq()
  local out = {}
  for id in pairs(DSDDB.records) do
    local who, n = Core.splitId(id)
    if who and n and n > (out[who] or 0) then out[who] = n end
  end
  return out
end

-- stores a record from anywhere (own or synced). Returns true when it was new.
function Core.store(rec)
  if type(rec) ~= "table" or type(rec.id) ~= "string" or DSDDB.records[rec.id] then return false end
  DSDDB.records[rec.id] = rec
  -- manual removals (kind X): only a character's own records, and in any order of arrival
  if rec.kind == "X" and rec.ref then
    local target = DSDDB.records[rec.ref]
    if target and target.who == rec.who and target.kind ~= "X" then target.removed = rec.id end
  elseif rec.kind ~= "X" then
    for _, x in pairs(DSDDB.records) do
      if x.kind == "X" and x.ref == rec.id and x.who == rec.who then rec.removed = x.id end
    end
  end
  if rec.kind == "K" and rec.st and rec.who then
    if (rec.st or 0) > (DSDDB.best[rec.who] or 0) then DSDDB.best[rec.who] = rec.st end
  end
  return true
end

----------------------------------------------------------------------------------------------------
-- Days. A day runs from local midnight to midnight ("2026-12-13"). Every friend works it out from the record's
-- own time, so a record lands on the same day for everyone in the same time zone.
----------------------------------------------------------------------------------------------------

-- a record that counts: not a removal entry and not removed
function Core.live(r) return r.kind ~= "X" and not r.removed end

function Core.dayKey(t) return date("%Y-%m-%d", t or time()) end
function Core.today() return Core.dayKey(time()) end

-- the day's first blood: its earliest kill by anyone we know of (a tie goes to the lower id). Everyone ends up
-- with the same answer once their records are synced, whoever announced first.
function Core.firstBlood(day)
  local best
  for _, r in pairs(DSDDB.records) do
    if r.kind == "K" and r.t and not r.removed and Core.dayKey(r.t) == day then
      if not best or r.t < best.t or (r.t == best.t and r.id < best.id) then best = r end
    end
  end
  return best
end

-- every day that has records, newest first (today always included)
function Core.days()
  local set, out = { [Core.today()] = true }, {}
  for _, r in pairs(DSDDB.records) do if r.t and Core.live(r) then set[Core.dayKey(r.t)] = true end end
  for d in pairs(set) do out[#out + 1] = d end
  table.sort(out, function(a, b) return a > b end)
  return out
end

-- K / D / A per character from every record we hold; day: only that day ("YYYY-MM-DD"), nil for all time.
-- best = the highest kill streak seen in those records.
function Core.kda(day)
  local out = {}
  for _, r in pairs(DSDDB.records) do
    local who = r.who
    if who and Core.live(r) and (not day or (r.t and Core.dayKey(r.t) == day)) then
      local s = out[who] or { k = 0, d = 0, a = 0, rumbles = 0, best = 0 }
      out[who] = s
      if r.kind == "K" then s.k = s.k + 1 elseif r.kind == "D" then s.d = s.d + 1 elseif r.kind == "A" then s.a = s.a + 1 end
      if r.rumble then s.rumbles = s.rumbles + 1 end
      if r.kind == "K" and (r.st or 0) > s.best then s.best = r.st end
    end
  end
  return out
end

function Core.ratio(s)
  if not s then return 0 end
  return (s.k + s.a) / math.max(1, s.d)
end

-- each character's kill streak right now: kills since their last death, over days too (yours live). A fall is no
-- death, so it never ends one.
function Core.currentStreaks()
  local out = {}
  local recs = {}
  for _, r in pairs(DSDDB.records) do
    if r.t and not r.removed and (r.kind == "K" or r.kind == "D") then recs[#recs + 1] = r end
  end
  table.sort(recs, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.id < b.id end)
  for _, r in ipairs(recs) do
    if r.kind == "K" then out[r.who] = r.st or ((out[r.who] or 0) + 1) else out[r.who] = 0 end
  end
  if not (DSD.Demo and DSD.Demo.swapped) then out[Core.me()] = Core.run.streak or 0 end
  return out
end

-- the Highlights tab: first blood today, live streaks, biggest rumbles, top killers, longest streaks,
-- the enemy the group hunts most and the one that kills the group most
local function bigger(a, b)
  if not b then return true end
  if a.n ~= b.n then return a.n > b.n end
  return (a.r.t or 0) > (b.r.t or 0)
end

function Core.highlights()
  local today = Core.today()
  local h = { firstBlood = Core.firstBlood(today), streaks = {}, killers = {}, hunted = {}, nemesis = {} }
  for who, n in pairs(Core.currentStreaks()) do
    if n > 0 then h.streaks[#h.streaks + 1] = { who = who, n = n } end
  end
  local kills, hunted, nemesis = {}, {}, {}
  for _, r in pairs(DSDDB.records) do
   if Core.live(r) then
    local isToday = r.t and Core.dayKey(r.t) == today
    local size = 1 + #(r.allies or {}) + math.max(#(r.enemies or {}), 1)
    if r.rumble and r.kind ~= "A" then
      local c = { n = size, r = r }
      if bigger(c, h.rumbleAll) then h.rumbleAll = c end
      if isToday and bigger(c, h.rumbleToday) then h.rumbleToday = c end
    end
    if r.kind == "K" then
      local c = { n = r.st or 1, r = r }
      if bigger(c, h.streakAll) then h.streakAll = c end
      if isToday and bigger(c, h.streakToday) then h.streakToday = c end
      if (r.mk or 1) >= 2 then
        local m = { n = r.mk, r = r }
        if bigger(m, h.multiAll) then h.multiAll = m end
      end
      if isToday then kills[r.who] = (kills[r.who] or 0) + 1 end
      if r.foe then
        hunted[r.foe] = hunted[r.foe] or { name = r.foe, c = r.fc, n = 0 }
        hunted[r.foe].n = hunted[r.foe].n + 1
      end
    elseif r.kind == "D" and r.foe then
      nemesis[r.foe] = nemesis[r.foe] or { name = r.foe, c = r.fc, n = 0 }
      nemesis[r.foe].n = nemesis[r.foe].n + 1
    end
   end
  end
  for who, n in pairs(kills) do h.killers[#h.killers + 1] = { who = who, n = n } end
  for _, x in pairs(hunted) do h.hunted[#h.hunted + 1] = x end
  for _, x in pairs(nemesis) do h.nemesis[#h.nemesis + 1] = x end
  local function byN(a, b) if a.n ~= b.n then return a.n > b.n end return (a.who or a.name) < (b.who or b.name) end
  table.sort(h.streaks, byN) table.sort(h.killers, byN) table.sort(h.hunted, byN) table.sort(h.nemesis, byN)
  return h
end

-- a character's profile sheet: who they killed most and who killed them most, by player and by class,
-- the average level of the players they killed (and of those who killed them), their best zone, first bloods
function Core.profile(name)
  local p = { name = name, k = 0, d = 0, a = 0, rumbles = 0, best = DSDDB.best[name] or 0, firstBloods = 0,
    killed = {}, killedBy = {}, classKilled = {}, classKilledBy = {}, zones = {}, recent = {} }
  local kills, deaths, zones = {}, {}, {}
  local ck, cd = {}, {}
  local lvK, nK, lvD, nD = 0, 0, 0, 0
  local days = {}
  for _, r in pairs(DSDDB.records) do
    if r.who == name and Core.live(r) then
      p.recent[#p.recent + 1] = r
      if r.rumble then p.rumbles = p.rumbles + 1 end
      if r.kind == "K" then
        p.k = p.k + 1
        if r.t then days[Core.dayKey(r.t)] = true end
        if r.foe then
          kills[r.foe] = kills[r.foe] or { name = r.foe, c = r.fc, n = 0 }
          kills[r.foe].n = kills[r.foe].n + 1
        end
        if r.fc then ck[r.fc] = (ck[r.fc] or 0) + 1 end
        if r.fl then lvK, nK = lvK + r.fl, nK + 1 end
        if r.z then zones[r.z] = (zones[r.z] or 0) + 1 end
      elseif r.kind == "D" then
        p.d = p.d + 1
        if r.foe then
          deaths[r.foe] = deaths[r.foe] or { name = r.foe, c = r.fc, n = 0 }
          deaths[r.foe].n = deaths[r.foe].n + 1
        end
        if r.fc then cd[r.fc] = (cd[r.fc] or 0) + 1 end
        if r.fl then lvD, nD = lvD + r.fl, nD + 1 end
      elseif r.kind == "A" then
        p.a = p.a + 1
      end
    end
  end
  for day in pairs(days) do
    local fb = Core.firstBlood(day)
    if fb and fb.who == name then p.firstBloods = p.firstBloods + 1 end
  end
  local function byN(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end
  for _, x in pairs(kills) do p.killed[#p.killed + 1] = x end
  for _, x in pairs(deaths) do p.killedBy[#p.killedBy + 1] = x end
  for c, n in pairs(ck) do p.classKilled[#p.classKilled + 1] = { name = c, n = n } end
  for c, n in pairs(cd) do p.classKilledBy[#p.classKilledBy + 1] = { name = c, n = n } end
  for z, n in pairs(zones) do p.zones[#p.zones + 1] = { name = z, n = n } end
  table.sort(p.killed, byN) table.sort(p.killedBy, byN) table.sort(p.classKilled, byN)
  table.sort(p.classKilledBy, byN) table.sort(p.zones, byN)
  table.sort(p.recent, function(a, b) return (a.t or 0) > (b.t or 0) end)
  p.avgKillLevel = nK > 0 and (lvK / nK) or nil
  p.avgDeathLevel = nD > 0 and (lvD / nD) or nil
  return p
end

-- manual changes, newest first: records added by hand and removals (for the Highlights log)
function Core.manualLog(n)
  local out = Core.records(function(r) return r.man or r.kind == "X" end, true)
  while n and #out > n do table.remove(out) end
  return out
end

-- every record that counts, newest first; filter(rec) -> bool. all: also removed records and removal entries
function Core.records(filter, all)
  local out = {}
  for _, r in pairs(DSDDB.records) do
    if (all or Core.live(r)) and (not filter or filter(r)) then out[#out + 1] = r end
  end
  table.sort(out, function(a, b)
    if (a.t or 0) ~= (b.t or 0) then return (a.t or 0) > (b.t or 0) end
    return a.id > b.id
  end)
  return out
end

-- your own character's level, XP and so on, also sent to friends (Sync)
function Core.updateSelf()
  if DSD.Demo and DSD.Demo.swapped then return DSDDB.chars[Core.me()] or {} end   -- never your real stats in demo
  local me = Core.me()
  local c = DSDDB.chars[me] or {}
  DSDDB.chars[me] = c
  c.level = Num(call(UnitLevel, "player")) or c.level
  c.xp = Num(call(UnitXP, "player")) or c.xp
  c.xpMax = Num(call(UnitXPMax, "player")) or c.xpMax
  local _, classFile = call(UnitClass, "player")
  c.class = Str(classFile) or c.class
  local _, raceFile = call(UnitRace, "player")
  c.race = Str(raceFile) or c.race
  local ilvl = call(GetAverageItemLevel)
  c.ilvl = Num(ilvl) and math.floor(Num(ilvl) + 0.5) or c.ilvl
  local hk = call(GetPVPLifetimeStats)
  c.hk = Num(hk) or c.hk
  c.guild = Str(call(GetGuildInfo, "player")) or c.guild
  c.seen = time()
  c.mine = true
  return c
end

----------------------------------------------------------------------------------------------------
-- Who is around: enemy players, and friendly players in combat (for rumble / assist detail)
----------------------------------------------------------------------------------------------------

local ALLIANCE = { Human = true, Dwarf = true, NightElf = true, Gnome = true, Draenei = true, Worgen = true,
  VoidElf = true, LightforgedDraenei = true, DarkIronDwarf = true, KulTiran = true, Mechagnome = true }
local HORDE = { Orc = true, Scourge = true, Tauren = true, Troll = true, BloodElf = true, Goblin = true,
  Nightborne = true, HighmountainTauren = true, MagharOrc = true, ZandalariTroll = true, Vulpera = true }

local function enemyRace(raceFile)
  local mine = Str(call(UnitFactionGroup, "player"))
  if not raceFile then return nil end
  if mine == "Alliance" then
    if HORDE[raceFile] then return true end
    if ALLIANCE[raceFile] then return false end
  elseif mine == "Horde" then
    if ALLIANCE[raceFile] then return true end
    if HORDE[raceFile] then return false end
  end
  return nil
end

local seen = {}             -- [name] = { t, enemy, combat, class, level, race, guid }
local SEEN_FOR = 45         -- seconds a sighting counts toward "who was in the fight"
local fight = { start = 0, active = false, ended = 0 }

function Core.inWorld()
  local inside, kind = call(IsInInstance)
  if Secret(inside) then return false end
  if inside and kind == "pvp" and DSDDB and Core.S().countBG then return true end   -- "Count battlegrounds"
  if inside then return false end
  return kind ~= "pvp" and kind ~= "arena"
end

-- where you stand: map id and x, y in thousandths of that map, or nil (indoors, instances, no position).
-- The same read Grudgekeeper's War Map uses (LibForever MyPosition).
function Core.position()
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
  local inside = call(IsInInstance)
  if inside == true and not Secret(inside) then return nil end
  local m = Num(call(C_Map.GetBestMapForUnit, "player"))
  if not m then return nil end
  local pos = call(C_Map.GetPlayerMapPosition, m, "player")
  if type(pos) ~= "table" and type(pos) ~= "userdata" then return nil end
  local ok, x, y = pcall(function() return pos:GetXY() end)
  x, y = ok and Num(x), ok and Num(y)
  if not x or not y or (x == 0 and y == 0) then return nil end
  return m, math.floor(x * 1000 + 0.5), math.floor(y * 1000 + 0.5)
end

function Core.myLevel()
  if DSD.Demo and DSD.Demo.swapped then return (DSDDB.chars[Core.me()] or {}).level end
  local l = Num(call(UnitLevel, "player"))
  return (l and l > 0) and l or nil
end

function Core.noteUnit(unit)
  if not call(UnitExists, unit) or not call(UnitIsPlayer, unit) then return end
  if call(UnitIsUnit, unit, "player") then return end
  local name = Core.unitName(unit)
  if not name then return end
  local enemy = call(UnitIsEnemy, "player", unit)
  if Secret(enemy) then return end
  local combat = call(UnitAffectingCombat, unit)
  if Secret(combat) then combat = nil end
  local s = seen[name] or {}
  seen[name] = s
  s.t = GetTime()
  s.enemy = enemy and true or false
  if combat then s.combat = GetTime() end
  local _, classFile = call(UnitClass, unit)
  s.class = Str(classFile) or s.class
  local lvl = Num(call(UnitLevel, unit))
  if lvl and lvl > 0 then s.level = lvl end
  local _, raceFile = call(UnitRace, unit)
  s.race = Str(raceFile) or s.race
  local g = call(UnitGUID, unit)
  if Str(g) then s.guid = g end
end

local function scanNameplates()
  for i = 1, 40 do
    local u = "nameplate" .. i
    if call(UnitExists, u) then Core.noteUnit(u) end
  end
end

local function groupUnits()
  local out = {}
  local raid = call(IsInRaid)
  local n = (raid and call(GetNumGroupMembers) or call(GetNumSubgroupMembers)) or 0
  for i = 1, n do out[#out + 1] = (raid and "raid" or "party") .. i end
  return out
end

local function groupmateName(guid)
  if not Str(guid) then return nil end
  for _, u in ipairs(groupUnits()) do
    if call(UnitGUID, u) == guid or call(UnitGUID, u .. "pet") == guid then
      return Core.unitName(u) or "a groupmate"
    end
  end
  return nil
end

-- the players around right now: allies (friendly, fighting), enemies. "victim" is always an enemy.
function Core.snapshot(victim)
  scanNameplates()
  for _, u in ipairs(groupUnits()) do Core.noteUnit(u) end
  local now = GetTime()
  local since = now - SEEN_FOR
  if fight.active and fight.start < since then since = fight.start end
  local allies, enemies, info = {}, {}, {}
  local me = Core.me()
  for name, s in pairs(seen) do
    if s.t >= since and name ~= me then
      local add = false
      if s.enemy then
        if name ~= victim then enemies[#enemies + 1] = name end
        add = true
      elseif s.combat and s.combat >= since then
        allies[#allies + 1] = name
        add = true
      end
      if add and (s.class or s.level) then info[name] = { c = s.class, l = s.level } end
    end
  end
  table.sort(allies) table.sort(enemies)
  if victim then table.insert(enemies, 1, victim) end
  return allies, enemies, info
end

----------------------------------------------------------------------------------------------------
-- Streaks and multi-kills (the announcer, DSD_Announce.lua, plays what this decides)
----------------------------------------------------------------------------------------------------

Core.run = { kills = 0, streak = 0, multi = 0, lastKillAt = nil }   -- your live streak (kept over /reload: Core.loadRun)

-- the live streak is saved per character, so /reload and logging out do not end it (only a death does)
function Core.loadRun()
  local me = Core.me()
  local r = DSDDB.runs[me]
  if type(r) ~= "table" then r = {} DSDDB.runs[me] = r end
  r.kills, r.streak, r.multi, r.lastKillAt = 0, tonumber(r.streak) or 0, 0, nil
  r.zoneRun = type(r.zoneRun) == "table" and r.zoneRun or {}
  Core.run = r
  return r
end

-- what the announcer should call out for the kill just made: a list of slots, multi-kill first
function Core.callouts(run)
  local out = {}
  if run.firstBlood then              -- the first kill of the day, by anyone in your friend group
    out[#out + 1] = "first_blood"
  end
  if run.multi >= 2 then
    local MULTI = { [2] = "double_kill", [3] = "triple_kill", [4] = "ultra_kill" }
    out[#out + 1] = MULTI[run.multi] or "rampage"
  end
  if run.streak >= 3 then
    local STREAK = DSD.STREAK_ORDER
    out[#out + 1] = STREAK[math.min(run.streak, 10) - 2]   -- past 10: Beyond Godlike again (4.0.0)
  end
  if #out == 0 then out[1] = "kill" end
  return out
end

-- kill streak slots for 3, 4, ... 10 kills without dying
DSD.STREAK_ORDER = { "killing_spree", "dominating", "mega_kill", "unstoppable", "wicked_sick",
  "monster_kill", "godlike", "holy_shit" }

local function registerKill()
  local run = Core.run
  local now = GetTime()
  run.kills = run.kills + 1
  run.streak = run.streak + 1
  local window = Core.S().multiWindow or 18
  if run.lastKillAt and now - run.lastKillAt <= window then run.multi = run.multi + 1 else run.multi = 1 end
  run.lastKillAt = now
  local me = Core.me()
  if run.streak > (DSDDB.best[me] or 0) then DSDDB.best[me] = run.streak end
  return run
end

-- the whole streak ends (any death but a fall): also every zone's run of kills
local function endStreak()
  local run = Core.run
  run.ended = run.streak
  run.streak, run.multi, run.lastKillAt = 0, 0, nil
end

----------------------------------------------------------------------------------------------------
-- Making records
----------------------------------------------------------------------------------------------------

local function zone()
  return Str(call(GetRealZoneText)) or Str(call(GetZoneText)) or "?", Str(call(GetSubZoneText))
end

local function victimOf(guid)
  if not Str(guid) or not guid:find("^Player%-") then return nil end
  local ok, _, classFile, _, raceFile, _, name = pcall(GetPlayerInfoByGUID, guid)
  if not ok then return nil end
  name = Core.short(name)
  if not name then return nil end
  local s = seen[name]
  if not s and not name:find(" ", 1, true) then        -- the client left the surname off: find them by first name
    for full, e in pairs(seen) do
      if Core.firstName(full) == name and (not e.guid or e.guid == guid) then name, s = full, e break end
    end
  end
  local enemy
  if s and s.guid == guid then enemy = s.enemy else enemy = enemyRace(Str(raceFile)) end
  if s and enemy == nil then enemy = s.enemy end
  if not enemy then return nil end
  local level = s and s.level
  if not level and call(UnitGUID, "target") == guid then
    local l = Num(call(UnitLevel, "target"))
    if l and l > 0 then level = l end
  end
  return { name = name, class = Str(classFile) or (s and s.class), race = Str(raceFile) or (s and s.race), level = level }
end

local function nextId()
  local me = Core.me()
  local n = (DSDDB.seq[me] or 0) + 1
  -- never reuse a number a friend already holds for us (a reinstalled addon starts at 0)
  local held = Core.maxSeq()[me] or 0
  if n <= held then n = held + 1 end
  DSDDB.seq[me] = n
  return me, n
end

-- a kill, death or assist you add by hand (tracking missed it). Marked manual everywhere and shared like any
-- record; no announcer, and it does not touch your live streak.
function Core.addManual(kind, foeName, foeClass, foeLevel)
  if DSD.Demo and DSD.Demo.swapped then return nil, DSD.L("Demo mode is on. Switch it off first.") end
  if not ({ K = 1, D = 1, A = 1 })[kind] then return nil, DSD.L("Pick kill, death or assist.") end
  foeName = Core.short(foeName)
  if not foeName then return nil, DSD.L("Type the enemy player's name (First Last).") end
  foeName = foeName:gsub("(%S)(%S*)", function(a, b) return a:upper() .. b:lower() end)
  local me, n = nextId()
  local z, sub = zone()
  local rec = { id = me .. "-" .. n, who = me, kind = kind, t = time(), z = z, sub = sub, man = true,
    foe = foeName, fc = foeClass, fl = foeLevel, allies = {}, enemies = { foeName }, info = {}, ml = Core.myLevel() }
  if foeClass or foeLevel then rec.info[foeName] = { c = foeClass, l = foeLevel } end
  Core.store(rec)
  Core.changed()
  if DSD.Sync then DSD.Sync.broadcast(rec) end
  return rec
end

-- take back one of your own records: a removal entry (kind X) that everyone gets, and the record stops counting
function Core.removeManual(id)
  if DSD.Demo and DSD.Demo.swapped then return nil, DSD.L("Demo mode is on. Switch it off first.") end
  local target = DSDDB.records[id]
  local me = Core.me()
  if not target or target.who ~= me or target.kind == "X" then return nil, DSD.L("You can only remove your own records.") end
  if target.removed then return nil, DSD.L("Already removed.") end
  local _, n = nextId()
  local rec = { id = me .. "-" .. n, who = me, kind = "X", t = time(), ref = id, refKind = target.kind,
    foe = target.foe, fc = target.fc, allies = {}, enemies = {} }
  Core.store(rec)
  Core.changed()
  if DSD.Sync then DSD.Sync.broadcast(rec) end
  return rec
end

function Core.newRecord(kind, foe, extra)
  local me, n = nextId()
  local z, sub = zone()
  local allies, enemies, info = Core.snapshot(foe and foe.name)
  if foe and foe.name then info[foe.name] = { c = foe.class, l = foe.level } end
  local rec = {
    id = me .. "-" .. n, who = me, kind = kind, t = time(), z = z, sub = sub,
    foe = foe and foe.name, fc = foe and foe.class, fl = foe and foe.level, fr = foe and foe.race,
    allies = allies, enemies = enemies, info = info,   -- info[name] = { c = class file, l = level }
    ml = Core.myLevel(),                               -- your level then (grey kills, David vs Goliath)
  }
  -- where it was (map id, x and y in thousandths): a death keeps the spot you fell on
  local m, x, y
  if kind == "D" and Core.deathSpot and GetTime() - Core.deathSpot.at < 20 then
    m, x, y = Core.deathSpot.m, Core.deathSpot.x, Core.deathSpot.y
  else
    m, x, y = Core.position()
  end
  rec.m, rec.x, rec.y = m, x, y
  -- a team kill: a DSD friend in your group fought beside you
  local inGroup = {}
  for _, u in ipairs(groupUnits()) do local nm = Core.unitName(u) if nm then inGroup[nm] = true end end
  for _, a in ipairs(allies) do if inGroup[a] and Core.isFriend(a) then rec.tm = a break end end
  -- a rumble: more than you and them - an ally fighting beside you, or more than one enemy around
  rec.rumble = (#allies > 0 or #enemies > 1) or nil
  for k, v in pairs(extra or {}) do rec[k] = v end
  Core.store(rec)
  return rec
end

local settled = {}       -- [guid] = GetTime(): a death a PARTY_KILL already explained
local engaged = {}       -- [guid] = GetTime(): enemy players you had targeted in a fight

local function finish(rec)
  Core.changed()
  if DSD.Sync then DSD.Sync.broadcast(rec) end
end

local function onPartyKill(attacker, target)
  if Secret(attacker) or Secret(target) or not Str(target) then return end
  if not target:find("^Player%-") or not Core.inWorld() then return end
  local mine = attacker == call(UnitGUID, "player") or (call(UnitExists, "pet") and attacker == call(UnitGUID, "pet"))
  settled[target] = GetTime()
  if mine then
    if not Core.S().trackKills then return end
    local v = victimOf(target)
    if not v then return end
    local today = Core.today()
    local firstOfDay = Core.firstBlood(today) == nil
    local Stats = DSD.Stats
    local zoneNow = Stats.zoneOfMap((Core.position())) or Stats.zoneOf({ z = (zone()) })
    local before = zoneNow and Stats.holders("all")[zoneNow]
    local run = registerKill()
    run.firstBlood = firstOfDay
    local rec = Core.newRecord("K", v, { st = run.streak, mk = run.multi })
    if firstOfDay then DSDDB.fbSeen = DSDDB.fbSeen or {} DSDDB.fbSeen[today] = rec.id end
    finish(rec)
    if DSD.Announce then DSD.Announce.ownKill(rec, Core.killContext(rec, run, before)) end
    return
  end
  -- a groupmate's blow on an enemy you were fighting: your assist
  local with = groupmateName(attacker)
  if not with or not Core.S().trackAssists then return end
  if not (fight.active or GetTime() - (fight.ended or 0) < 10) then return end
  local v = victimOf(target)
  if not v then return end
  local rec = Core.newRecord("A", v, { by = with })
  finish(rec)
  if DSD.Announce then DSD.Announce.assist(rec) end
end

-- an enemy player died and no PARTY_KILL of yours or your group's took it: an assist when you were on them
local function onUnitDied(guid)
  if Secret(guid) or not Str(guid) or not guid:find("^Player%-") or not Core.inWorld() then return end
  local died = GetTime()
  C_Timer.After(1, function()
    if settled[guid] and settled[guid] >= died - 2 then return end
    settled[guid] = GetTime()
    if not Core.S().trackAssists then return end
    if not engaged[guid] or died - engaged[guid] > 20 then return end
    local v = victimOf(guid)
    if not v then return end
    local rec = Core.newRecord("A", v, { by = "someone else" })
    finish(rec)
    if DSD.Announce then DSD.Announce.assist(rec) end
  end)
end

-- your death: the recap names the blow; it counts when that name is an enemy player seen around you
local recapId
local deathPending = false

local function fromRecap()
  if not (C_DeathRecap and C_DeathRecap.GetRecapEvents) then return nil end
  local id = recapId
  if C_DeathRecap.GetRecapLink then
    local link = Str(call(C_DeathRecap.GetRecapLink))
    if link then id = tonumber(link:match("|Hdeath:(%d+)|h")) or id end
  end
  local events = call(C_DeathRecap.GetRecapEvents, id)
  if type(events) ~= "table" or Secret(events) or #events == 0 then return nil end
  local blow = events[1]
  for _, e in ipairs(events) do
    if type(e) == "table" and Num(e.overkill) and Num(e.overkill) > 0 then blow = e break end
  end
  local name = type(blow) == "table" and Core.short(blow.sourceName) or nil
  if name and not seen[name] and not name:find(" ", 1, true) then
    for full in pairs(seen) do if Core.firstName(full) == name then return full end end
  end
  return name
end

-- a death by falling: the death recap names no enemy, only the environment ("Falling")
local function fellToDeath()
  if not (C_DeathRecap and C_DeathRecap.GetRecapEvents) then return false end
  local events = call(C_DeathRecap.GetRecapEvents, recapId)
  if type(events) ~= "table" or Secret(events) or #events == 0 then return false end
  local blow = events[1]
  for _, e in ipairs(events) do
    if type(e) == "table" and Num(e.overkill) and Num(e.overkill) > 0 then blow = e break end
  end
  local env = type(blow) == "table" and Str(blow.environmentalType)
  return env ~= nil and env:lower() == "falling"
end
Core._fellToDeath = fellToDeath

-- what the announcer needs for your kill: milestones, levels, zones won back or taken over
function Core.killContext(rec, run, before)
  local Stats = DSD.Stats
  local info = Stats.info(rec)
  local ctx = { firstBlood = run.firstBlood, multi = run.multi or 1, streak = run.streak or 1,
    lifetime = info.lifetime, today = Stats.todayKills(rec.who), foeLevel = rec.fl, myLevel = rec.ml,
    liberated = info.liberated, goliath = info.goliath }
  ctx.milestones = Stats.milestones(ctx.lifetime, ctx.streak, ctx.today)
  local zid = Stats.zoneOf(rec)
  if zid and #Core.friendList() > 0 then
    local after = Stats.holders("all")[zid]
    if after and after.who == rec.who and before and before.who ~= rec.who then ctx.captured = zid end
  end
  return ctx
end

local function resolveDeath()
  deathPending = false
  if fellToDeath() then
    -- a fall counts nowhere: no death in K/D, the streak goes on. Only the Gravity fail call (and a count for the
    -- Flight Student trophy)
    local c = DSDDB.chars[Core.me()]
    if c then c.falls = (c.falls or 0) + 1 end
    if DSD.Sync then DSD.Sync.statsChanged() end
    if DSD.Announce and DSD.Announce.fall then DSD.Announce.fall() end
    return
  end
  endStreak()                                    -- any other death ends the streak (as in DotA), PvP or not
  if not Core.S().trackDeaths or not Core.inWorld() then return end
  local name = fromRecap()
  local s = name and seen[name]
  if not (s and s.enemy and GetTime() - s.t < 120) then
    -- no enemy player named: still a death for the streak, but not a PvP death
    return
  end
  local rec = Core.newRecord("D", { name = name, class = s.class, level = s.level, race = s.race })
  finish(rec)
  if DSD.Announce then
    local info = DSD.Stats.info(rec)
    DSD.Announce.death(rec, { nemesis = info.nemesis, lowfail = info.lowfail, ended = Core.run.ended or 0 })
  end
end

local function onPlayerDead()
  local feign = call(UnitIsFeignDeath, "player")
  if feign == true and not Secret(feign) then return end
  local m, x, y = Core.position()
  Core.deathSpot = m and { m = m, x = x, y = y, at = GetTime() } or nil
  if deathPending then return end
  deathPending = true
  C_Timer.After(1.5, resolveDeath)
end

----------------------------------------------------------------------------------------------------
-- Events
----------------------------------------------------------------------------------------------------

local ev = CreateFrame("Frame")
Core.eventFrame = ev
local handlers = {}

handlers.PARTY_KILL = onPartyKill
handlers.UNIT_DIED = onUnitDied
handlers.PLAYER_TARGET_DIED = function() onUnitDied(call(UnitGUID, "target")) end
handlers.PLAYER_DEAD = onPlayerDead
handlers.PLAYER_REGEN_DISABLED = function()
  fight.active, fight.start = true, GetTime()
  scanNameplates()
end
handlers.PLAYER_REGEN_ENABLED = function()
  fight.active, fight.ended = false, GetTime()
end
handlers.NAME_PLATE_UNIT_ADDED = function(unit) Core.noteUnit(unit) end
handlers.UPDATE_MOUSEOVER_UNIT = function() Core.noteUnit("mouseover") end
handlers.PLAYER_TARGET_CHANGED = function()
  Core.noteUnit("target")
  local g = call(UnitGUID, "target")
  if Str(g) and g:find("^Player%-") and call(UnitIsEnemy, "player", "target") == true then engaged[g] = GetTime() end
end
handlers.UNIT_TARGET = function(unit)
  if unit and Str(unit) and (unit:find("^party") or unit:find("^raid")) then Core.noteUnit(unit .. "target") end
end
handlers.CHAT_MSG_SYSTEM = function(text)
  text = Str(text)
  local id = text and text:match("|Hdeath:(%d+)|h")
  if id then recapId = tonumber(id) end
end
handlers.PLAYER_XP_UPDATE = function()
  Core.updateSelf()
  if DSD.Sync then DSD.Sync.statsChanged() end
end
handlers.PLAYER_LEVEL_UP = handlers.PLAYER_XP_UPDATE

ev:SetScript("OnEvent", function(_, event, ...)
  local fn = handlers[event]
  if fn then
    local demo = DSD.Demo
    local ok, err
    if demo and demo.swapped then ok, err = demo.withReal(fn, ...) else ok, err = pcall(fn, ...) end
    if not ok and DSD.debug then print("DSD error in " .. event .. ": " .. tostring(err)) end
  end
end)

function Core.start()
  Core.loadRun()
  for event in pairs(handlers) do pcall(ev.RegisterEvent, ev, event) end
  -- keep engaged-enemy marks fresh while you keep a target in a fight
  C_Timer.NewTicker(2, function()
    if not fight.active then return end
    local g = call(UnitGUID, "target")
    if Str(g) and g:find("^Player%-") and call(UnitIsEnemy, "player", "target") == true then engaged[g] = GetTime() end
    scanNameplates()
  end)
end

-- the smoke test and /dsd test use these
Core._handlers = handlers
Core._seen = seen
