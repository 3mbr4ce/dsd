-- DSD headless tests: lua5.1 tests/run_tests.lua (from the repo root or tests/)
local here = arg[0]:match("^(.*)/[^/]*$") or "."
package.path = here .. "/?.lua;" .. package.path
local M = require("wow_mock")
local DIR = here .. "/../DSD"
local pass, fail = 0, 0
local function check(name, cond, extra)
  if cond then pass = pass + 1 else fail = fail + 1 print("FAIL: " .. name .. (extra and ("  " .. tostring(extra)) or "")) end
end

-- two friends, each running DSD
local A = M.newClient({ first = "Ember", surname = "Brace" })
local B = M.newClient({ first = "Kara", surname = "Stone" })
local clients = { ["Ember Brace"] = A, ["Kara Stone"] = B }
local online = { ["Ember Brace"] = true, ["Kara Stone"] = true }
M.route = function(from, prefix, msg, ch, to)
  local target = clients[to]
  local me = from.units.player.name .. " " .. from.units.player.surname
  if not target or not online[to] then
    local line = ("No player named '%s' is currently playing."):format(to)
    from.fire("CHAT_MSG_SYSTEM", line)
    if from.systemLine(line) then from.leaked = (from.leaked or 0) + 1 end
    return
  end
  target.fire("CHAT_MSG_ADDON", prefix, msg, ch, me)
end

local function boot(env)
  local ns = M.load(env, DIR)
  env.fire("ADDON_LOADED", "DSD")
  env.fire("PLAYER_LOGIN")
  return ns
end
local a, b = boot(A), boot(B)

-- first start: empty dashboard, open, Add Friend visible
check("dashboard opens on first start", A.DSDMainFrame and A.DSDMainFrame:IsShown())
check("welcome said", A.chat[#A.chat] and A.chat[#A.chat]:find("Add Friend"))
local dash = a.UI.pages.dashboard
check("dashboard is the active tab", a.UI.activeTab == "dashboard")

-- add friends
local ok, msg = a.Core.addFriend("kara stone")
check("add friend", ok, msg)
check("friend name formatted", a.Core.friend("Kara Stone") and a.Core.friend("Kara Stone").name == "Kara Stone")
check("cannot add self", not a.Core.addFriend("Ember Brace"))
check("no duplicates", not a.Core.addFriend("Kara Stone"))
local ok2 = b.Core.addFriend("Ember")       -- first name only, completed when Ember answers
check("add by first name", ok2)
M.advance(10)
check("B learned Ember's surname", b.Core.friend("Ember Brace") ~= nil and b.DSDDB == nil)
check("B entry upgraded", B.DSDDB.friends["ember brace"] ~= nil and B.DSDDB.friends["ember"] == nil)
check("A got B's stats", A.DSDDB.chars["Kara Stone"] and A.DSDDB.chars["Kara Stone"].level == 30)

-- a world PvP kill by A: an enemy, with an ally fighting and a second enemy around -> rumble
A.units.nameplate1 = { name = "Grim", surname = "Tusk", level = 32, class = "WARRIOR", race = "Orc", guid = "Player-9-Grim", enemy = true }
A.units.nameplate2 = { name = "Vel", surname = "Ash", level = 33, class = "MAGE", race = "Troll", guid = "Player-9-Vel", enemy = true }
A.units.nameplate3 = { name = "Sir", surname = "Helps", level = 30, class = "WARRIOR", race = "Dwarf", guid = "Player-1-Sir", combat = true }
A.fire("PLAYER_REGEN_DISABLED")
A.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
A.fire("PARTY_KILL", "Player-1-Ember", "Player-9-Grim")
local recs = a.Core.records()
check("kill recorded", #recs == 1 and recs[1].kind == "K", #recs)
local r = recs[1]
check("record id", r.id == "Ember Brace-1", r.id)
check("victim named in full", r.foe == "Grim Tusk", r.foe)
check("victim class and level", r.fc == "WARRIOR" and r.fl == 32)
check("rumble detected", r.rumble == true)
check("ally seen", r.allies[1] == "Sir Helps")
check("enemies seen", #r.enemies == 2 and r.enemies[1] == "Grim Tusk", table.concat(r.enemies, ","))
M.advance(2)
check("first blood announced", table.concat(A.played, " "):find("first_blood", 1, true))
check("B got A's kill live", B.DSDDB.records["Ember Brace-1"] ~= nil)
check("B popup shown for friend kill", B.DSDPopup ~= nil)
check("B heard first blood for A's first kill of the day", table.concat(B.played, " "):find("first_blood", 1, true))
check("enemy level and class kept", r.info and r.info["Vel Ash"] and r.info["Vel Ash"].c == "MAGE" and r.info["Vel Ash"].l == 33)
check("ally level and class kept", r.info["Sir Helps"] and r.info["Sir Helps"].c == "WARRIOR")
local rb = B.DSDDB.records["Ember Brace-1"]
check("enemy level and class synced", rb and rb.info and rb.info["Vel Ash"] and rb.info["Vel Ash"].c == "MAGE"
  and rb.info["Vel Ash"].l == 33 and rb.enemies[1] == "Grim Tusk")
check("synced names stay plain", rb and rb.allies[1] == "Sir Helps")
check("B saw who drew first blood", B.DSDDB.fbSeen and B.DSDDB.fbSeen[a.Core.today()] == "Ember Brace-1")

-- multi-kill and streak: kills 2..12 quickly
local played = {}
local function lastVoices(env, from)
  local out = {}
  for i = from + 1, #env.played do
    local s = env.played[i]:match("Sounds\\([%w_]+)%.ogg$")
    if s and not s:find("^fx_") then out[#out + 1] = s end
  end
  return out
end
local expect = {
  [2] = { "double_kill" }, [3] = { "triple_kill", "killing_spree" }, [4] = { "ultra_kill", "dominating" },
  [5] = { "rampage", "mega_kill" }, [6] = { "rampage", "unstoppable" }, [7] = { "rampage", "wicked_sick" },
  [8] = { "rampage", "monster_kill" }, [9] = { "rampage", "godlike" }, [10] = { "rampage", "holy_shit" },
}
for k = 2, 12 do
  local g = "Player-9-E" .. k
  A.units["nameplate" .. (10 + k)] = { name = "Foe" .. k, surname = "X", level = 30, class = "ROGUE", race = "Undead", guid = g, enemy = true }
  A.fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. (10 + k))
  local before = #A.played
  A.fire("PARTY_KILL", "Player-1-Ember", g)
  M.advance(4)   -- the popups take their time; voices play as each popup starts
  local v = lastVoices(A, before)
  if expect[k] then
    check("callouts at kill " .. k, table.concat(v, ",") == table.concat(expect[k], ","), table.concat(v, ","))
  else
    local isStreak = false
    for _, s in ipairs(a.STREAK_ORDER) do if v[2] == s then isStreak = true end end
    check("random streak call after 10 (kill " .. k .. ")", v[1] == "rampage" and isStreak, table.concat(v, ","))
  end
end
check("best streak", A.DSDDB.best["Ember Brace"] == 12)
check("current streak shown", a.Core.currentStreaks()["Ember Brace"] == 12 and b.Core.currentStreaks()["Ember Brace"] == 12)
check("streak text", b.Announce.streakText({ st = 4, mk = 1 }) == "Kill streak: 4  (DOMINATING!)", b.Announce.streakText({ st = 4, mk = 1 }))
local hl = a.Core.highlights()
check("highlights: first blood today", hl.firstBlood and hl.firstBlood.id == "Ember Brace-1")
check("highlights: streak list", hl.streaks[1] and hl.streaks[1].who == "Ember Brace" and hl.streaks[1].n == 12)
check("highlights: biggest rumble", hl.rumbleAll and hl.rumbleAll.n >= 4, hl.rumbleAll and hl.rumbleAll.n)
check("highlights: longest streak", hl.streakAll and hl.streakAll.n == 12)
check("highlights: top killer", hl.killers[1] and hl.killers[1].who == "Ember Brace" and hl.killers[1].n == 12)
check("B heard A's own announcer for later kills", table.concat(B.played, " "):find("godlike", 1, true)
  and not table.concat(B.played, " "):find("an_enemy_has_been_slain", 1, true))
do  -- the option off: the generic notification again
  B.DSDDB.settings.friendAnnouncer = false
  b.Announce.friendEvent({ id = "Ember Brace-999", who = "Ember Brace", kind = "K", t = B.time(), st = 1, mk = 1, foe = "X Y" })
  M.advance(4)
  check("announcer off: an enemy has been slain", table.concat(B.played, " "):find("an_enemy_has_been_slain", 1, true))
  B.DSDDB.settings.friendAnnouncer = true
end

-- multi-kill window: a kill after 20 s is not a double kill
M.advance(30)
local before = #A.played
A.units.nameplate40 = { name = "Late", surname = "One", level = 30, class = "MAGE", race = "Orc", guid = "Player-9-Late", enemy = true }
A.fire("NAME_PLATE_UNIT_ADDED", "nameplate40")
A.fire("PARTY_KILL", "Player-1-Ember", "Player-9-Late")
M.advance(4)
local v = lastVoices(A, before)
check("no multi after window, streak continues", #v == 1 and v[1] ~= "rampage", table.concat(v, ","))
check("a plain kill plays a pep line", (a.Announce.killLine()):find("^kill_%d%d$") ~= nil)

-- death to an enemy: recorded, streak ends
A.recap = { { sourceName = "Grim Tusk", overkill = 100, spellName = "Mortal Strike" } }
A.fire("PLAYER_DEAD")
M.advance(2)
local deaths = a.Core.records(function(x) return x.kind == "D" end)
check("death recorded", #deaths == 1 and deaths[1].foe == "Grim Tusk")
check("streak reset", a.Core.run.streak == 0)
check("a funny death line played", table.concat(A.played, " "):find("death_[f_]*%d%d%.ogg") ~= nil)
A.DSDDB.settings.deathCalls = "female"
check("female set", (a.Announce.deathLine()):find("^death_f_") ~= nil)
A.DSDDB.settings.deathCalls = "male"
check("male set", (a.Announce.deathLine()):find("^death_%d") ~= nil)
A.DSDDB.settings.deathCalls = "off"
check("death calls off", a.Announce.deathLine() == nil)
A.DSDDB.settings.deathCalls = "mixed"
check("B heard an ally has been slain", table.concat(B.played, " "):find("an_ally_has_been_slain", 1, true))
check("KDA", a.Core.kda()["Ember Brace"].k == 13 and a.Core.kda()["Ember Brace"].d == 1)

-- not a player / friendly / own faction: ignored
A.units.nameplate41 = { name = "Fren", surname = "Dly", level = 30, class = "MAGE", race = "Human", guid = "Player-1-Fren" }
A.fire("NAME_PLATE_UNIT_ADDED", "nameplate41")
local n = #a.Core.records()
A.fire("PARTY_KILL", "Player-1-Ember", "Player-1-Fren")
A.fire("PARTY_KILL", "Player-1-Ember", "Creature-0-123")
check("friendly and NPC kills ignored", #a.Core.records() == n)

-- groupmate kill while fighting: assist
A.groupN = 1
A.units.party1 = { name = "Kara", surname = "Stone", level = 30, class = "MAGE", race = "Human", guid = "Player-1-Kara" }
A.units.nameplate42 = { name = "Ass", surname = "Ist", level = 30, class = "ROGUE", race = "Orc", guid = "Player-9-Ass", enemy = true }
A.fire("PLAYER_REGEN_DISABLED")
A.fire("NAME_PLATE_UNIT_ADDED", "nameplate42")
A.fire("PARTY_KILL", "Player-1-Kara", "Player-9-Ass")
local assists = a.Core.records(function(x) return x.kind == "A" end)
check("assist recorded", #assists == 1 and assists[1].by == "Kara Stone", assists[1] and assists[1].by)
A.groupN = 0

-- catch-up: B was offline while A made more records; B logs in and fetches them
M.advance(10)
online["Kara Stone"] = false
A.units.nameplate43 = { name = "Off", surname = "Line", level = 30, class = "ROGUE", race = "Orc", guid = "Player-9-Off", enemy = true }
A.fire("NAME_PLATE_UNIT_ADDED", "nameplate43")
A.fire("PARTY_KILL", "Player-1-Ember", "Player-9-Off")
M.advance(5)
check("offline whisper error hidden from chat", not A.leaked, A.leaked)
check("B is marked offline", A.DSDDB.friends["kara stone"].online == false)
online["Kara Stone"] = true
local total = 0 for _ in pairs(A.DSDDB.records) do total = total + 1 end
B.DSD.Sync.forceAll()
M.advance(60)
local totalB = 0 for _ in pairs(B.DSDDB.records) do totalB = totalB + 1 end
check("catch-up brought B every record", totalB == total, totalB .. "/" .. total)

-- relay: a third friend C gets A's records from B while A is offline
local C = M.newClient({ first = "Cid", surname = "Vale" })
clients["Cid Vale"], online["Cid Vale"] = C, true
local c = boot(C)
c.Core.addFriend("Kara Stone")
B.DSD.Core.addFriend("Cid Vale")
online["Ember Brace"] = false
C.DSD.Sync.forceAll()
M.advance(120)
local totalC = 0 for _ in pairs(C.DSDDB.records) do totalC = totalC + 1 end
check("relay: C got A's records through B", totalC == total, totalC .. "/" .. total)
local relayed = C.DSDDB.records["Ember Brace-1"]
check("relayed record keeps rumble detail", relayed and relayed.rumble and relayed.allies[1] == "Sir Helps")
check("relayed record marks the relay", relayed and relayed.via == "Kara Stone")

-- strangers are ignored
local cnt = 0 for _ in pairs(C.DSDDB.records) do cnt = cnt + 1 end
C.fire("CHAT_MSG_ADDON", "DSD1", "R~Evil Guy-1~K~1~X~~~~~~~~~~", "WHISPER", "Evil Guy")
local cnt2 = 0 for _ in pairs(C.DSDDB.records) do cnt2 = cnt2 + 1 end
check("messages from non-friends ignored", cnt == cnt2)

-- a new day: first blood again, for everyone. B and C kill in the same second: one first blood by the records.
M.jump(86400)
online["Ember Brace"] = true
local day2 = a.Core.today()
check("new day", day2 ~= a.Core.dayKey(A.DSDDB.records["Ember Brace-1"].t))
B.units.nameplate1 = { name = "Day", surname = "Two", level = 30, class = "ROGUE", race = "Orc", guid = "Player-9-Day2", enemy = true }
B.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
local pb, pa = #B.played, #A.played
B.fire("PARTY_KILL", "Player-1-Kara", "Player-9-Day2")
M.advance(3)
local function heard(env, from, slot)
  for i = from + 1, #env.played do if env.played[i]:find(slot .. ".ogg", 1, true) then return true end end
  return false
end
check("day 2: B's own first blood", heard(B, pb, "first_blood"))
check("day 2: A hears B's first blood", heard(A, pa, "first_blood"))
pa = #A.played
A.units.nameplate44 = { name = "Sec", surname = "Ond", level = 30, class = "ROGUE", race = "Orc", guid = "Player-9-Sec", enemy = true }
A.fire("NAME_PLATE_UNIT_ADDED", "nameplate44")
A.fire("PARTY_KILL", "Player-1-Ember", "Player-9-Sec")
M.advance(3)
check("day 2: A's next kill is no first blood", not heard(A, pa, "first_blood"))
check("day 2 first blood agreed", a.Core.firstBlood(day2).who == "Kara Stone" and b.Core.firstBlood(day2).who == "Kara Stone")
local k2 = a.Core.kda(day2)
check("day 2 KDA", k2["Ember Brace"].k == 1 and k2["Kara Stone"].k == 1, k2["Ember Brace"] and k2["Ember Brace"].k)
check("all-time KDA still totals", a.Core.kda()["Ember Brace"].k == 15, a.Core.kda()["Ember Brace"].k)
check("days listed", #a.Core.days() == 2)
a.UI.show(true)
a.UI.selectTab("dashboard")
a.UI.stepDay(1)
check("step to today", a.UI.day == day2, tostring(a.UI.day))
a.UI.stepDay(1)
check("step to yesterday", a.UI.day ~= nil and a.UI.day < day2)
a.UI.stepDay(1)
check("step wraps to all time", a.UI.day == nil)
a.UI.openCalendar()
check("calendar opens", A.DSDCalendar:IsShown())
A.DSDCalendar.cells[15]:Click()
a.UI.selectTab("fights")
a.UI.setDay(day2)
a.UI.setDay(nil)

-- day 3: A and B kill in the same second, before either hears the other: both call it, the records decide
M.jump(86400)
local day3 = a.Core.today()
A.units.nameplate45 = { name = "Tie", surname = "A", level = 30, class = "ROGUE", race = "Orc", guid = "Player-9-TieA", enemy = true }
B.units.nameplate45 = { name = "Tie", surname = "B", level = 30, class = "ROGUE", race = "Orc", guid = "Player-9-TieB", enemy = true }
A.fire("NAME_PLATE_UNIT_ADDED", "nameplate45") B.fire("NAME_PLATE_UNIT_ADDED", "nameplate45")
pa, pb = #A.played, #B.played
A.fire("PARTY_KILL", "Player-1-Ember", "Player-9-TieA")
B.fire("PARTY_KILL", "Player-1-Kara", "Player-9-TieB")
M.advance(4)
check("tie: both called their own first blood", heard(A, pa, "first_blood") and heard(B, pb, "first_blood"))
local fa, fb3 = a.Core.firstBlood(day3), b.Core.firstBlood(day3)
check("tie: both agree on one first blood", fa and fb3 and fa.id == fb3.id, (fa and fa.id) .. " / " .. (fb3 and fb3.id))

-- UI: every page refreshes, every look, popups in every style
for _, skin in ipairs({ "modern", "classic", "grudge" }) do
  A.DSDDB.settings.skin = skin
  a.UI.applySettings()
  for _, tab in ipairs({ "dashboard", "fights", "highlights", "friends", "settings" }) do a.UI.selectTab(tab) end
end
check("look switch", a.Style.skin == "grudge")
for _, style in ipairs({ "fire", "modern", "classic" }) do
  A.DSDDB.settings.popupStyle = style
  for _ = 1, 3 do a.Announce.testNext() end
  for _ = 1, 40 do local s = A.DSDPopup:GetScript("OnUpdate") s(A.DSDPopup, 0.1) end
end
a.Announce.testAll()
for _ = 1, 400 do A.DSDPopup:GetScript("OnUpdate")(A.DSDPopup, 0.1) end
a.Announce.unlock() a.Announce.lock()
-- popup duration setting: a 6 s popup is still up after 5 s, a 2 s one is gone
A.DSDDB.settings.popupDuration = 6
a.Announce.testReset() a.Announce.testNext()
for _ = 1, 50 do A.DSDPopup:GetScript("OnUpdate")(A.DSDPopup, 0.1) end
check("6 s popup still visible after 5 s", A.DSDPopup:IsShown())
for _ = 1, 20 do A.DSDPopup:GetScript("OnUpdate")(A.DSDPopup, 0.1) end
A.DSDDB.settings.popupDuration = 2
a.Announce.testReset() a.Announce.testNext()
for _ = 1, 25 do A.DSDPopup:GetScript("OnUpdate")(A.DSDPopup, 0.1) end
check("2 s popup gone after 2.5 s", not A.DSDPopup:IsShown())
A.DSDDB.settings.popupDuration = 2.5
check("popups ran", true)

-- own characters share one DSDDB: never a friend of yourself, alts listed on the dashboard
do
  A.DSDDB.friends["ember brace"] = { name = "Ember Brace", added = 1 }          -- the alt had added the main
  A.DSDDB.chars["Ember Alt"] = { level = 12, class = "MAGE", mine = true, seen = A.time() - 3600 }
  A.DSDDB.friends["ember alt"] = { name = "Ember Alt", added = 1 }
  local dropped = a.Core.cleanOwnFriends()
  check("own: main and alt dropped from friends", #dropped == 2 and not A.DSDDB.friends["ember brace"]
    and not A.DSDDB.friends["ember alt"] and A.DSDDB.friends["kara stone"] ~= nil, #dropped)
  check("own: alts listed", a.Core.alts()[1] == "Ember Alt" and #a.Core.alts() == 1)
  check("own: alt can't be added as friend", not a.Core.addFriend("Ember Alt"))
  check("own: friend still addable", a.Core.isOwn("Kara Stone") == false)
  a.UI.selectTab("dashboard")
  check("own: dashboard renders", a.UI.activeTab == "dashboard")
  A.DSDDB.chars["Ember Alt"] = nil
end

-- 3.0: profile sheets, sortable lists, fights search
do
  local pr = a.Core.profile("Ember Brace")
  check("profile: kills counted", pr.k > 0 and pr.killed[1] ~= nil and pr.killed[1].n >= 1)
  check("profile: class killed most", pr.classKilled[1] and pr.classKilled[1].name == "ROGUE", pr.classKilled[1] and pr.classKilled[1].name)
  check("profile: average level", pr.avgKillLevel and pr.avgKillLevel >= 30 and pr.avgKillLevel <= 33, pr.avgKillLevel)
  check("profile: first bloods", pr.firstBloods >= 1)
  a.UI.openProfile("Kara Stone")
  check("profile sheet opens", A.DSDProfile:IsShown())
  A.DSDProfile:Hide()
  -- sorting a list by a column, both ways, empty values last
  local holder = A.CreateFrame("Frame")
  local L = a.UI.list(holder, 5, 20, { { w = 100, key = "Name", sort = function(x) return x.n end },
    { w = 50, key = "Num", sort = function(x) return x.v end } }, { header = true, render = function() end })
  L:SetData({ { n = "b", v = 2 }, { n = "A", v = nil }, { n = "c", v = 9 } })
  L.headerRow.sorters[2]:Click()
  check("sort: numbers most to least first", L.data[1].v == 9 and L.data[2].v == 2 and L.data[3].v == nil)
  L.headerRow.sorters[2]:Click()
  check("sort: click again reverses, empty still last", L.data[1].v == 2 and L.data[3].v == nil)
  L.headerRow.sorters[1]:Click()
  check("sort: text A to Z", L.data[1].n == "A" and L.data[3].n == "c")
  -- search
  local r = { who = "Ember Brace", kind = "K", foe = "Grim Tusk", fc = "WARRIOR", z = "Hillsbrad Foothills", allies = { "Sir Helps" } }
  check("search: enemy", a.UI.fightMatches(r, "grim"))
  check("search: zone and event together", a.UI.fightMatches(r, "hillsbrad kill"))
  check("search: ally", a.UI.fightMatches(r, "helps"))
  check("search: no match", not a.UI.fightMatches(r, "tanaris"))
  for _, tab in ipairs({ "dashboard", "fights", "highlights", "friends", "settings" }) do a.UI.selectTab(tab) end
end

-- resizing: pages lay out for a bigger window
for name, pg in pairs(a.UI.pages) do
  if pg.layout then pg.layout(1300, 800) pg.layout(a.UI.PAGE_W, a.UI.PAGE_H) end
end
check("resize layouts ran", true)

-- manual entries: add a missed kill, remove one of yours; shared and marked for everyone
do
  local kBefore = a.Core.kda()["Ember Brace"].k
  local rec = a.Core.addManual("K", "missed foe", "HUNTER", 33)
  check("manual: added", rec and rec.man and rec.foe == "Missed Foe" and rec.kind == "K")
  M.advance(2)
  check("manual: counts", a.Core.kda()["Ember Brace"].k == kBefore + 1)
  local rb = B.DSDDB.records[rec.id]
  check("manual: synced with its mark", rb and rb.man == true and rb.foe == "Missed Foe")
  check("manual: in B's log", b.Core.manualLog(4)[1] and b.Core.manualLog(4)[1].id == rec.id)
  -- remove an older real kill of A
  local old = A.DSDDB.records["Ember Brace-2"]
  local x = a.Core.removeManual(old.id)
  check("manual: removal entry", x and x.kind == "X" and x.ref == old.id)
  M.advance(2)
  check("manual: removed record stops counting", a.Core.kda()["Ember Brace"].k == kBefore and old.removed == x.id)
  check("manual: removal synced", B.DSDDB.records["Ember Brace-2"].removed == x.id and b.Core.kda()["Ember Brace"].k == kBefore)
  check("manual: removal in B's log", b.Core.manualLog(4)[1].kind == "X")
  check("manual: removal text", b.UI.manualText(b.Core.manualLog(4)[1]):find("removed", 1, true) ~= nil)
  check("manual: cannot remove a friend's record", not a.Core.removeManual("Kara Stone-1"))
  check("manual: cannot remove twice", not a.Core.removeManual(old.id))
  -- a removal that arrives before its record still applies
  local orphan = { id = "Kara Stone-900", who = "Kara Stone", kind = "X", ref = "Kara Stone-899", t = 1 }
  a.Core.store(orphan)
  a.Core.store({ id = "Kara Stone-899", who = "Kara Stone", kind = "K", t = 1, foe = "Late Foe" })
  check("manual: removal before record", A.DSDDB.records["Kara Stone-899"].removed == "Kara Stone-900")
  -- a stranger cannot remove someone else's record
  a.Core.store({ id = "Kara Stone-901", who = "Kara Stone", kind = "X", ref = "Ember Brace-3", t = 1 })
  check("manual: removals only by the owner", not A.DSDDB.records["Ember Brace-3"].removed)
  -- catch-up: Q answers include removal entries
  local msg = a.Sync.recordMsg(x)
  check("manual: removal message has its target", msg:find("Ember Brace-2", 1, true) ~= nil)
  a.UI.openManual()
  check("manual panel opens", A.DSDManual:IsShown())
  a.UI.selectTab("highlights") a.UI.selectTab("fights")
end

-- demo mode: made-up data on screen, real data untouched, still tracked and shared, never sent
do
  local realRecords, realFriends = A.DSDDB.records, A.DSDDB.friends
  local nReal = 0 for _ in pairs(realRecords) do nReal = nReal + 1 end
  local sentBefore = #(A.sent or {})
  a.Demo.set(true)
  check("demo: shows made-up records", A.DSDDB.records ~= realRecords and next(A.DSDDB.records) ~= nil)
  check("demo: made-up friends", A.DSDDB.friends["thalia brightwind"] ~= nil)
  check("demo: you are made up too", a.Core.me() == "Aric Vale" and a.Core.alts()[1] == "Bree Vale")
  local realName = false
  for id, r in pairs(A.DSDDB.records) do
    if r.who == "Ember Brace" or r.who == "Kara Stone" or id:find("Ember", 1, true) then realName = true end
    for _, n in ipairs(r.allies or {}) do if n == "Ember Brace" or n == "Kara Stone" then realName = true end end
  end
  for n in pairs(A.DSDDB.chars) do if n == "Ember Brace" or n == "Kara Stone" then realName = true end end
  check("demo: no real names anywhere", not realName)
  a.Core.updateSelf()
  check("demo: real stats stay out", A.DSDDB.chars["Aric Vale"].level == 38 and not A.DSDDB.chars["Ember Brace"])
  local hd = a.Core.highlights()
  check("demo: first blood today", hd.firstBlood ~= nil)
  for _, tab in ipairs({ "dashboard", "fights", "highlights", "friends", "settings" }) do a.UI.selectTab(tab) end
  a.UI.setDay(a.Core.today()) a.UI.setDay(nil)
  check("demo: friends locked", not a.Core.addFriend("Some One"))
  -- a real kill during demo goes into the real records and is shared with B
  A.units.nameplate60 = { name = "Demo", surname = "Victim", level = 30, class = "ROGUE", race = "Orc", guid = "Player-9-DemoV", enemy = true }
  A.fire("NAME_PLATE_UNIT_ADDED", "nameplate60")
  A.fire("PARTY_KILL", "Player-1-Ember", "Player-9-DemoV")
  M.advance(3)
  local n2 = 0 for _ in pairs(realRecords) do n2 = n2 + 1 end
  check("demo: real kill still recorded", n2 == nReal + 1, n2 - nReal)
  local gotIt = false
  for _, r in pairs(B.DSDDB.records) do if r.foe == "Demo Victim" then gotIt = true end end
  check("demo: real kill still shared", gotIt)
  local leaked = false
  for _, r in pairs(B.DSDDB.records) do if r.who == "Thalia Brightwind" then leaked = true end end
  check("demo: nothing made up reaches friends", not leaked and not B.DSDDB.friends["thalia brightwind"])
  check("demo: still showing demo after the event", A.DSDDB.records ~= realRecords)
  a.Demo.set(false)
  check("demo off: real data back", A.DSDDB.records == realRecords and A.DSDDB.friends == realFriends
    and a.Core.me() == "Ember Brace")
  a.Demo.set(true)
  A.fire("PLAYER_LOGOUT")
  check("demo: logout puts real data back before saving", A.DSDDB.records == realRecords)
  a.Demo.set(false)
  check("demo: off after logout swap", A.DSDDB.records == realRecords and not a.Demo.on)
end

-- volume levels
A.DSDDB.settings.volume = 50
local p0 = #A.played
a.Announce.sound("godlike")
check("volume 50 plays the v50 file", A.played[p0 + 1]:find("v50\\godlike.ogg", 1, true))
A.DSDDB.settings.volume = 0
p0 = #A.played
a.Announce.sound("godlike")
check("volume 0 is silent", #A.played == p0)

-- WoW sounds mode: no voice lines, game sounds by event
A.DSDDB.settings.volume = 100
A.DSDDB.settings.voiceMode = "wow"
p0 = #A.played
a.Announce.sound("first_blood") a.Announce.sound("kill_03") a.Announce.sound("death_f_02")
check("wow mode plays game sounds", A.played[p0 + 1] == "soundkit:8959" and A.played[p0 + 2] == "soundkit:878"
  and A.played[p0 + 3] == "soundkit:8960", table.concat(A.played, " ", p0 + 1))
A.DSDDB.settings.voiceMode = "voices"

-- the game's Options > AddOns page
check("options page registered", A.optionsCategory ~= nil and A.optionsPanel ~= nil)
A.optionsPanel:Show()
A.optionsPanel:GetScript("OnShow")(A.optionsPanel)
check("options page built", A.optionsPanel.built == true)
A.SlashCmdList.DSD("about")
check("/dsd about opens it", A.openedCategory == 42)

-- slash
A.SlashCmdList.DSD("add Some Body")
check("slash add", A.DSDDB.friends["some body"] ~= nil)
A.SlashCmdList.DSD("remove Some Body")
check("slash remove", A.DSDDB.friends["some body"] == nil)
A.SlashCmdList.DSD("")
A.SlashCmdList.DSD("help")

local unk = {}
for k in pairs(M.unknown) do unk[#unk + 1] = k end
table.sort(unk)
print("widget methods used (mocked as no-ops): " .. table.concat(unk, ", "))
print(string.format("%d passed, %d failed", pass, fail))
os.exit(fail == 0 and 0 or 1)
