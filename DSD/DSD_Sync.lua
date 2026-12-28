-- DSD: Deal Some Death - sharing kills and stats with friends over hidden addon whispers
--
-- No guild and no channel needed: every message is a C_ChatInfo.SendAddonMessage WHISPER to a character on
-- your DSD friend list, and DSD only listens to characters on that list. Addon whispers reach the same faction
-- only, and trial / Veteran accounts cannot send them.
--
-- Messages (prefix DSD1, fields split by "~", each under 255 bytes):
--   H~<reply>~<ver>~<level>~<xp>~<xpMax>~<class>~<race>~<ilvl>~<hk>~<guild>~<map colour>~<falls>
--                                   hello / stats beacon (map colour and falls since 4.0.0)
--   S~<who>:<n>,<who>:<n>,...       the highest record number I hold, per character (catch-up summary)
--   Q~<who>~<n>                     please send me <who>'s records after number n
--   R~<id>~<kind>~<t>~<foe>~<class>~<level>~<race>~<zone>~<rumble>~<st>~<mk>~<by>~<allies>~<enemies>
--     ~<manual>~<removed id>~<its kind>~<map>~<x>~<y>~<my level>~<team friend>   (the tail since 0.9.2 / 4.0.0)
--                                   one record (yours live, or anyone's when answering Q: that relays them)
local ADDON, DSD = ...
local Core = DSD.Core

local Sync = {}
DSD.Sync = Sync

local PREFIX = "DSD1"
local SEND_EVERY = 0.3        -- seconds between two messages from the queue
local MAX_ANSWER = 60         -- records sent for one Q
local BEACON_EVERY = 300      -- seconds between stats beacons to online friends
local OFFLINE_RETRY = 300     -- seconds before an offline (or DSD-less) friend is tried again

local queue = {}
local lastBeacon, statsDirty = 0, false

local function clean(v, n)
  v = tostring(v == nil and "" or v):gsub("[~|\n\r]", ""):gsub(",", " ")
  return v:sub(1, n or 40)
end

local function enabled() return DSDDB and Core.S().sync and not (DSD.Demo and DSD.Demo.swapped) end

----------------------------------------------------------------------------------------------------
-- Sending
----------------------------------------------------------------------------------------------------

-- "No player named ... is currently playing." after whispering an offline friend: hidden, and they are offline
local pendingTo = {}          -- [lower name] = GetTime() of our last whisper
local NOT_FOUND = ERR_CHAT_PLAYER_NOT_FOUND_S or "No player named '%s' is currently playing."
local notFoundPattern = "^" .. NOT_FOUND:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)") .. "$"

local function systemFilter(_, _, msg)
  if Core.Secret(msg) or type(msg) ~= "string" then return false end
  local who = msg:match(notFoundPattern)
  who = who and Core.short(who)
  if not who then return false end
  local at = pendingTo[who:lower()]
  if at and GetTime() - at < 10 then
    local f = Core.friend(who)
    if f then f.online, f.triedAt = false, time() end
    return true
  end
  return false
end

local function friendOnlineByList(name)
  if not (C_FriendList and C_FriendList.GetFriendInfo) then return nil end
  local info = Core.call(C_FriendList.GetFriendInfo, name)
  if type(info) ~= "table" or Core.Secret(info) then return nil end
  if Core.Secret(info.connected) then return nil end
  return info.connected and true or false
end

-- whether a whisper to this friend makes sense now. The game's friend list may only say "online" (4.0.3: its
-- "offline" is not trusted any more: with names like "First Last" it can answer for the wrong entry, and then
-- nothing was ever sent to a friend who was clearly online and talking to us). Whispering someone offline only costs
-- a hidden "No player named ..." line.
function Sync.reachable(f)
  if friendOnlineByList(f.name) == true then return true end
  if f.online then return true end
  if f.heardAt and time() - f.heardAt < 600 then return true end
  return not f.triedAt or time() - f.triedAt > OFFLINE_RETRY
end

local function rawSend(msg, to)
  if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
  pendingTo[to:lower()] = GetTime()
  pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, "WHISPER", to)
end

function Sync.send(msg, to)
  if not enabled() or not to then return end
  queue[#queue + 1] = { msg = msg:sub(1, 250), to = to }
end

local function pump()
  local item = table.remove(queue, 1)
  if item then rawSend(item.msg, item.to) end
end

local function each(fn)
  for _, f in pairs(DSDDB.friends) do fn(f) end
end

----------------------------------------------------------------------------------------------------
-- Messages
----------------------------------------------------------------------------------------------------

local function helloMsg(reply)
  local c = Core.updateSelf()
  return table.concat({ "H", reply and "1" or "0", DSD.VERSION, c.level or "", c.xp or "", c.xpMax or "",
    c.class or "", c.race or "", c.ilvl or "", c.hk or "", clean(c.guild, 30), Core.S().mapColor or "", c.falls or "" }, "~")
end

function Sync.hello(name, reply)
  if not enabled() then return end
  local f = Core.friend(name)
  if not f then return end
  f.triedAt = time()
  Sync.send(helloMsg(reply), f.name)
end

-- class files by number, so a name can carry its class and level in a few bytes: "Name/4/34"
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK",
  "MONK", "DRUID", "DEMONHUNTER", "EVOKER" }
local CLASS_NUM = {}
for i, c in ipairs(CLASSES) do CLASS_NUM[c] = i end

local function list(t, room, info)
  local out, used = {}, 0
  for _, n in ipairs(t or {}) do
    local s = clean(n, 30)
    local x = info and info[n]
    if x then s = s .. "/" .. (CLASS_NUM[x.c or ""] or "") .. "/" .. (x.l or "") end
    if used + #s + 1 > room then break end
    out[#out + 1] = s
    used = used + #s + 1
  end
  return table.concat(out, ",")
end

function Sync.recordMsg(r)
  local head = table.concat({ "R", r.id, r.kind, r.t or 0, clean(r.foe, 30), r.fc or "", r.fl or "", r.fr or "",
    clean(r.z, 30), r.rumble and "1" or "", r.st or "", r.mk or "", clean(r.by, 30) }, "~")
  -- after the lists: manual flag, removed record id, its kind (older versions ignore these fields)
  local tail = "~" .. (r.man and "1" or "") .. "~" .. (r.ref or "") .. "~" .. (r.refKind or "")
    .. "~" .. (r.m or "") .. "~" .. (r.x or "") .. "~" .. (r.y or "") .. "~" .. (r.ml or "") .. "~" .. clean(r.tm, 30)
  if tail == "~~~~~~~~" then tail = "" end
  local room = 245 - #head - #tail
  local allies = list(r.allies, math.floor(room / 2), r.info)
  local enemies = list(r.enemies, room - #allies - 2, r.info)
  return head .. "~" .. allies .. "~" .. enemies .. tail
end

local function parseRecord(p, sender)
  local id = p[2]
  local who, n = Core.splitId(id)
  if not who or not n or not ({ K = 1, D = 1, A = 1, X = 1 })[p[3]] then return nil end
  if p[3] == "X" and (p[17] or "") == "" then return nil end
  local info = {}
  local function split(s)
    local t = {}
    for x in tostring(s or ""):gmatch("[^,]+") do
      local name, c, l = x:match("^(.-)/(%d*)/(%d*)$")
      if name and name ~= "" then
        t[#t + 1] = name
        info[name] = { c = CLASSES[tonumber(c) or 0], l = tonumber(l) }
      else
        t[#t + 1] = x
      end
    end
    return t
  end
  local rec = {
    id = id, who = who, kind = p[3], t = tonumber(p[4]), foe = p[5] ~= "" and p[5] or nil,
    fc = p[6] ~= "" and p[6] or nil, fl = tonumber(p[7]), fr = p[8] ~= "" and p[8] or nil,
    z = p[9] ~= "" and p[9] or nil, rumble = p[10] == "1" or nil, st = tonumber(p[11]), mk = tonumber(p[12]),
    by = p[13] ~= "" and p[13] or nil, allies = split(p[14]), enemies = split(p[15]),
    via = sender ~= who and sender or nil,
  }
  rec.info = info
  rec.man = p[16] == "1" or nil
  rec.m, rec.x, rec.y, rec.ml = tonumber(p[19]), tonumber(p[20]), tonumber(p[21]), tonumber(p[22])
  rec.tm = (p[23] or "") ~= "" and p[23] or nil
  if p[3] == "X" then
    rec.ref = p[17]
    rec.refKind = ({ K = "K", D = "D", A = "A" })[p[18] or ""]
  end
  return rec
end

-- my holdings as S messages
local function sendSummary(to)
  local parts = {}
  for who, n in pairs(Core.maxSeq()) do parts[#parts + 1] = clean(who, 30) .. ":" .. n end
  local msg = "S~"
  for _, part in ipairs(parts) do
    if #msg + #part + 1 > 240 then Sync.send(msg, to) msg = "S~" end
    msg = msg .. part .. ","
  end
  Sync.send(msg, to)
end

local function onMessage(text, sender)
  text = text:gsub("[|\n\r]", "")        -- no escape codes (links, textures, colours) from the wire
  local p = {}
  for field in (text .. "~"):gmatch("([^~]*)~") do p[#p + 1] = field end
  local kind = p[1]
  local f = Core.friend(sender)
  if not f then return end
  f.online, f.lastSeen, f.triedAt, f.heardAt = true, time(), nil, time()
  f.msgs = (f.msgs or 0) + 1

  if kind == "H" then
    local c = DSDDB.chars[f.name] or {}
    DSDDB.chars[f.name] = c
    c.ver, c.level, c.xp, c.xpMax = p[3], tonumber(p[4]) or c.level, tonumber(p[5]), tonumber(p[6])
    c.class, c.race = p[7] ~= "" and p[7] or c.class, p[8] ~= "" and p[8] or c.race
    c.ilvl, c.hk, c.guild = tonumber(p[9]) or c.ilvl, tonumber(p[10]) or c.hk, p[11] ~= "" and p[11] or nil
    c.color, c.falls = tonumber(p[12]) or c.color, tonumber(p[13]) or c.falls
    c.seen = time()
    if p[2] == "1" then Sync.send(helloMsg(false), f.name) end
    sendSummary(f.name)
    Core.changed()
  elseif kind == "S" then
    local mine = Core.maxSeq()
    for who, n in tostring(p[2] or ""):gmatch("([^:,]+):(%d+)") do
      n = tonumber(n)
      if n and n > (mine[who] or 0) then Sync.send("Q~" .. who .. "~" .. (mine[who] or 0), f.name) end
    end
  elseif kind == "Q" then
    local who, after = p[2], tonumber(p[3]) or 0
    local function seq(r) local _, n = Core.splitId(r.id) return n or 0 end
    local recs = Core.records(function(r) return r.who == who and seq(r) > after end, true)
    table.sort(recs, function(a, b) return seq(a) < seq(b) end)
    for i = 1, math.min(#recs, MAX_ANSWER) do Sync.send(Sync.recordMsg(recs[i]), f.name) end
  elseif kind == "R" then
    local r = parseRecord(p, f.name)
    if r and Core.store(r) then
      f.gotAt = time()
      Core.changed()
      -- live: the friend's own kill, just now
      if r.who == f.name and not r.man and r.kind ~= "X" and r.t and math.abs(time() - r.t) < 120 and DSD.Announce then
        DSD.Announce.friendEvent(r)
      end
    end
  end
end

----------------------------------------------------------------------------------------------------
-- Public
----------------------------------------------------------------------------------------------------

-- a new record of mine: to every friend who can hear it now (the rest get it at catch-up)
function Sync.broadcast(rec)
  if not enabled() then return end
  local msg = Sync.recordMsg(rec)
  each(function(f) if Sync.reachable(f) then Sync.send(msg, f.name) end end)
end

function Sync.helloAll()
  if not enabled() then return end
  each(function(f) if Sync.reachable(f) then Sync.hello(f.name, true) end end)
end

-- "Sync now": everyone, even friends marked offline
function Sync.forceAll()
  if not enabled() then return end
  each(function(f) f.triedAt = nil Sync.hello(f.name, true) end)
end

function Sync.statsChanged() statsDirty = true end

-- /dsd status: what sharing looks like right now, per friend
function Sync.status()
  local out = {}
  local held = {}
  for _, r in pairs(DSDDB.records) do if r.who then held[r.who] = (held[r.who] or 0) + 1 end end
  out[#out + 1] = DSD.L("Sharing: %s, %d messages waiting to be sent.", Core.S().sync and DSD.L("on") or DSD.L("off"), #queue)
  for _, f in ipairs(Core.friendList()) do
    local c = DSDDB.chars[f.name] or {}
    local function ago(t) if not t then return DSD.L("never") end return DSD.L("%d min ago", math.floor((time() - t) / 60)) end
    out[#out + 1] = DSD.L("%s: %s, DSD %s, %d fights of theirs here, last message %s, last new fight %s, friend list says %s.",
      f.name, f.online and DSD.L("online") or DSD.L("offline"), c.ver or "?", held[f.name] or 0, ago(f.heardAt or f.lastSeen),
      ago(f.gotAt), tostring(friendOnlineByList(f.name)))
  end
  return out
end

function Sync.start()
  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
  local addFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
  if addFilter then pcall(addFilter, "CHAT_MSG_SYSTEM", systemFilter) end
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("CHAT_MSG_ADDON")
  ev:SetScript("OnEvent", function(_, _, prefix, text, channel, sender)
    if prefix ~= PREFIX or channel ~= "WHISPER" then return end
    if Core.Secret(text) or Core.Secret(sender) or type(text) ~= "string" then return end
    if not enabled() then return end
    local ok, err = DSD.Demo.withReal(onMessage, text, Core.short(sender))
    if not ok and DSD.debug then print("DSD sync error: " .. tostring(err)) end
  end)
  C_Timer.NewTicker(SEND_EVERY, pump)
  C_Timer.After(6, Sync.helloAll)                      -- catch-up at login
  C_Timer.NewTicker(30, function()
    local now = GetTime()
    if now - lastBeacon >= BEACON_EVERY or (statsDirty and now - lastBeacon >= 60) then
      lastBeacon, statsDirty = now, false
      if enabled() then
        local msg = helloMsg(false)
        each(function(f) if f.online and Sync.reachable(f) then Sync.send(msg, f.name) end end)
      end
    end
  end)
end

Sync._onMessage = onMessage
Sync._queue = queue
