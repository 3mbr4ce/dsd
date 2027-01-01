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

-- first start: the three quick choices, then Home
check("first start screen opens", A.DSDMainFrame and A.DSDMainFrame:IsShown() and a.UI.ui.first == true)
check("first start: tabs hidden", not a.UI.ui.tabs.home:IsShown())
a.UI.pages.first.cards[2]:Click()
check("first start: preset picked", A.DSDDB.settings.preset == "fbonly")
a.UI.pages.first.cards[1]:Click()
a.UI.pages.first.start:Click()
check("first start done", A.DSDDB.settings.setupDone == true and a.UI.activeTab == "home" and not a.UI.ui.first)
b.UI.pages.first.start:Click()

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
  -- 5 and 10: the new milestone line ("5 in a row") replaces the old lines of that kill (voice lines: Mixed)
  [5] = { "streak_05" }, [6] = { "rampage", "unstoppable" }, [7] = { "rampage", "wicked_sick" },
  [8] = { "rampage", "monster_kill" }, [9] = { "rampage", "godlike" }, [10] = { "streak_10" },
  [11] = { "rampage", "holy_shit" }, [12] = { "rampage", "holy_shit" },
}
for k = 2, 12 do
  local g = "Player-9-E" .. k
  A.units["nameplate" .. (10 + k)] = { name = "Foe" .. k, surname = "X", level = 30, class = "ROGUE", race = "Undead", guid = g, enemy = true }
  A.fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. (10 + k))
  local before = #A.played
  A.fire("PARTY_KILL", "Player-1-Ember", g)
  M.advance(4)   -- the popups take their time; voices play as each popup starts
  local v = lastVoices(A, before)
  check("callouts at kill " .. k, table.concat(v, ",") == table.concat(expect[k], ","), table.concat(v, ","))
end
check("best streak", A.DSDDB.best["Ember Brace"] == 12)
check("current streak shown", a.Core.currentStreaks()["Ember Brace"] == 12 and b.Core.currentStreaks()["Ember Brace"] == 12)
check("streak text", b.Announce.streakText({ st = 4, mk = 1 }) == "Kill streak: 4  (Dominating)", b.Announce.streakText({ st = 4, mk = 1 }))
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
a.UI.selectTab("home")
check("home tab", a.UI.activeTab == "home" and a.UI.pages.home:IsShown())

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
local TABS = { "home", "map", "fights", "board", "friends", "settings" }
for _, look in ipairs({ "modern", "blizzard", "grudge" }) do
  A.DSDDB.settings.look = look
  a.UI.applySettings()
  for _, tab in ipairs(TABS) do a.UI.selectTab(tab) end
end
check("look switch", a.Theme.look == "grudge")
A.DSDDB.settings.look = "modern"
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
  a.UI.selectTab("home")
  check("own: home renders", a.UI.activeTab == "home")
  A.DSDDB.chars["Ember Alt"] = nil
end

-- 3.0: profile sheets, sortable lists, fights search
do
  local pr = a.Core.profile("Ember Brace")
  check("profile: kills counted", pr.k > 0 and pr.killed[1] ~= nil and pr.killed[1].n >= 1)
  check("profile: class killed most", pr.classKilled[1] and pr.classKilled[1].name == "ROGUE", pr.classKilled[1] and pr.classKilled[1].name)
  check("profile: average level", pr.avgKillLevel and pr.avgKillLevel >= 30 and pr.avgKillLevel <= 33, pr.avgKillLevel)
  check("profile: first bloods", pr.firstBloods >= 1)
  a.UI.selectTab("home")
  a.UI.showProfile("Kara Stone")
  check("profile: a friend in the sidebar", a.UI.profileName() == "Kara Stone" and a.UI.ui.side:IsShown())
  a.UI.refreshSide()
  check("profile: back button for a friend", a.UI.ui.side.back:IsShown())
  a.UI.showProfile(nil)
  check("profile: back to you", a.UI.profileName() == "Ember Brace")
  a.UI.toggleSide()
  check("profile: hidden", not a.UI.ui.side:IsShown())
  a.UI.toggleSide()
  -- sorting a table by a column, both ways
  local holder = A.CreateFrame("Frame")
  local tb = a.Theme.table(holder, { { key = "n", title = "Name", sort = true, desc = false }, { key = "v", title = "Num", sort = true } }, 20)
  tb:SetData({ { cells = { n = "b", v = 2 }, sort = { n = "b", v = 2 } }, { cells = { n = "A", v = 0 }, sort = { n = "A", v = -1 } },
    { cells = { n = "c", v = 9 }, sort = { n = "c", v = 9 } } })
  tb.heads[2]:Click()
  check("sort: numbers most to least first", tb.rows[1].data.sort.v == 9 and tb.rows[3].data.sort.v == -1, tb.rows[1].data.sort.v)
  tb.heads[2]:Click()
  check("sort: click again reverses", tb.rows[1].data.sort.v == -1)
  tb.heads[1]:Click()
  check("sort: text A to Z", tb.rows[1].data.sort.n == "A" and tb.rows[3].data.sort.n == "c", tb.rows[1].data.sort.n)
  -- fights search and filters
  local fp = a.UI.pages.fights
  a.UI.selectTab("fights")
  fp.search:SetText("grim")
  local shown = 0 for _, r in ipairs(fp.rows) do if r:IsShown() then shown = shown + 1 end end
  check("search: enemy", shown >= 1 and fp.rows[1].rec.foe == "Grim Tusk", shown)
  fp.search:SetText("tanaris")
  check("search: no match", not fp.rows[1]:IsShown() and fp.empty:IsShown())
  fp.search:SetText("")
  fp.seg.buttons[3]:Click()
  check("filter: deaths", fp.rows[1].rec.kind == "D")
  fp.seg.buttons[1]:Click()
  check("fight card", fp.sel ~= nil and fp.card.title:IsShown())
  for _, tab in ipairs(TABS) do a.UI.selectTab(tab) end
end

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
  check("manual panel opens", a.UI.ui.manual:IsShown())
  a.UI.ui.manual.add:Click()
  check("manual panel: needs a name", a.UI.ui.manual:IsShown() and a.UI.ui.manual.msg:GetText() ~= "")
  a.UI.ui.manual.name:SetText("panel foe")
  a.UI.ui.manual.add:Click()
  check("manual panel: added", not a.UI.ui.manual:IsShown() and a.Core.records()[1].foe == "Panel Foe")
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
  for _, tab in ipairs(TABS) do a.UI.selectTab(tab) end
  local mp = a.UI.pages.map
  a.UI.selectTab("map")
  for v = 1, 2 do for per = 1, 4 do mp.state.view, mp.state.period = v, per mp:Refresh() end end
  local held = a.Stats.holders("all")
  local any = next(held)
  check("demo: friends hold zones", any ~= nil)
  mp:OpenZone(any, 4)
  check("demo: a zone opens", mp.state.zone == any)
  check("demo: points on the board", a.Stats.weekBoard()[1] ~= nil)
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


-- 4.0: levels, points, zones, falls, voice line sets, own sound files, streak over /reload, settings, map, German
A.DSDDB.settings.volume = 100
do
  local St = a.Stats
  check("grey level 30", St.greyLevel(30) == 22, St.greyLevel(30))
  check("grey level 60", St.greyLevel(60) == 51 and St.greyLevel(5) == 0)
  check("grey kill", St.isGrey(20, 30) and not St.isGrey(25, 30))
  check("goliath and low fail", St.isGoliath(35, 30) and St.isLowFail(20, 30) and not St.isLowFail(21, 30))
  -- a position on the map, sent to friends
  A.C_Map = { GetBestMapForUnit = function() return 1424 end,
    GetPlayerMapPosition = function() return { GetXY = function() return 0.5, 0.25 end } end,
    GetMapInfo = function(id) return { mapID = id, name = id == 1424 and "Hillsbrad Foothills" or nil } end }
  local m, x, y = a.Core.position()
  check("position", m == 1424 and x == 500 and y == 250, tostring(m) .. " " .. tostring(x))
  A.units.nameplate70 = { name = "Map", surname = "Foe", level = 31, class = "PRIEST", race = "Undead", guid = "Player-9-MapF", enemy = true }
  A.fire("NAME_PLATE_UNIT_ADDED", "nameplate70")
  A.fire("PARTY_KILL", "Player-1-Ember", "Player-9-MapF")
  M.advance(3)
  local mine = a.Core.records(function(r) return r.foe == "Map Foe" end)[1]
  check("kill has a spot and your level", mine and mine.m == 1424 and mine.x == 500 and mine.y == 250 and mine.ml == 30)
  local theirs = B.DSDDB.records[mine.id]
  check("spot synced", theirs and theirs.m == 1424 and theirs.x == 500 and theirs.ml == 30)
  check("zone by spot", St.zoneOf(mine) == 1424)
  check("zone by name", St.zoneOf({ z = "Hillsbrad Foothills" }) == 1424)
  check("points: a fair kill gives one", (St.info(mine).pts or 0) >= 1, St.info(mine).pts)
  local sum = St.summary("Ember Brace", "all")
  check("summary counts", sum.k > 10 and sum.pts > 0, sum.k .. "/" .. sum.pts)
  local z = St.zones("Ember Brace", "all")[1424]
  check("zone balance", z and z.k >= 1, z and z.k)
  check("someone holds Hillsbrad", St.holders("all")[1424] ~= nil)
  check("week board", St.weekBoard()[1] ~= nil)
  check("trophies list", #a.Trophies.LIST >= 19 and a.Trophies.count("Ember Brace").total == #a.Trophies.LIST)
  check("classes", St.classes("Ember Brace")[1] ~= nil)
  -- a fall: no death, streak goes on, the gravity call
  local stBefore, dBefore = a.Core.run.streak, St.summary("Ember Brace", "all").d
  A.recap = { { environmentalType = "Falling", overkill = 50 } }
  local p0 = #A.played
  A.fire("PLAYER_DEAD")
  M.advance(4)
  check("fall: streak goes on", a.Core.run.streak == stBefore and stBefore > 0, stBefore)
  check("fall: no death counted", St.summary("Ember Brace", "all").d == dBefore)
  check("fall: gravity fail call", table.concat(A.played, " ", p0 + 1):find("gravity_fail", 1, true) ~= nil)
  check("fall: counted for the trophy", (A.DSDDB.chars["Ember Brace"].falls or 0) >= 1)
  -- the streak survives /reload: a new session loads it again
  local keep = a.Core.run.streak
  a.Core.run = {}
  a.Core.loadRun()
  check("streak over reload", a.Core.run.streak == keep)
  -- voice line sets
  local function voicesOf(fn)
    local q0 = #A.played
    fn()
    M.advance(8)
    local out = {}
    for i = q0 + 1, #A.played do local v = A.played[i]:match("Sounds\\([%w_]+)%.ogg$") if v and not v:find("^fx_") then out[#out + 1] = v end end
    return table.concat(out, ",")
  end
  local ctx = { streak = 5, multi = 1, milestones = { streak = 5 } }
  A.DSDDB.settings.voiceSet = "classic"
  check("classic: old line", voicesOf(function() a.Announce.ownKill({ foe = "X Y", fc = "MAGE", st = 5, mk = 1 }, ctx) end) == "mega_kill")
  A.DSDDB.settings.voiceSet = "new"
  check("new: milestone line", voicesOf(function() a.Announce.ownKill({ foe = "X Y", fc = "MAGE", st = 5, mk = 1 }, ctx) end) == "streak_05")
  check("new: quiet between milestones", voicesOf(function()
    a.Announce.ownKill({ foe = "X Y", fc = "MAGE", st = 12, mk = 1 }, { streak = 12, multi = 1, milestones = {} }) end) == "")
  A.DSDDB.settings.voiceSet = "mixed"
  check("mixed: holy shit past 10", voicesOf(function()
    a.Announce.ownKill({ foe = "X Y", fc = "MAGE", st = 12, mk = 1 }, { streak = 12, multi = 1, milestones = {} }) end) == "holy_shit")
  check("lifetime beats streak", voicesOf(function()
    a.Announce.ownKill({ foe = "X Y", fc = "MAGE", st = 5, mk = 1 }, { streak = 5, multi = 1, milestones = { lifetime = 100, streak = 5 } }) end) == "lifetime_0100")
  check("nemesis on death", voicesOf(function() a.Announce.death({ foe = "X Y", fc = "MAGE" }, { nemesis = 5 }) end) == "nemesis")
  -- per call: voice off, own file
  a.Announce.setPref("mega_kill", "v", false)
  check("preset turns custom", A.DSDDB.settings.preset == "custom")
  A.DSDDB.settings.voiceSet = "classic"
  check("call voice off", voicesOf(function() a.Announce.ownKill({ foe = "X Y", fc = "MAGE", st = 5, mk = 1 }, ctx) end) == "")
  a.Announce.setPref("mega_kill", "v", true)
  a.Announce.setPref("mega_kill", "s", "03")
  local q0 = #A.played
  a.Announce.ownKill({ foe = "X Y", fc = "MAGE", st = 5, mk = 1 }, ctx)
  M.advance(8)
  check("own file plays", table.concat(A.played, " ", q0 + 1):find("Custom\\03.ogg", 1, true) ~= nil)
  check("own file used by", a.Announce.usedBy("03")[1].id == "mega_kill")
  a.Announce.setPreset("default")
  check("preset keeps the file", a.Announce.pref("mega_kill").s == "03" and a.Announce.pref("double_kill").v == true)
  a.Announce.resetCalls()
  A.DSDDB.settings.voiceSet = "mixed"
  check("custom files found", #a.Announce.customFiles == a.Announce.MAX_CUSTOM)
  -- settings: every page, search, reset, show all
  a.UI.selectTab("settings")
  A.DSDDB.settings.showAll = true
  for _, pg in ipairs(a.Settings.PAGES) do a.Settings.open(pg.key) end
  check("settings: every page built", a.Settings.ui.contents.own ~= nil and a.Settings.ui.contents.fb ~= nil)
  a.Settings.ui.search:SetText("bounty")
  check("settings search finds a row", a.Settings.ui.resultRows[1] and a.Settings.ui.resultRows[1]:IsShown()
    and a.Settings.ui.resultRows[1].t:GetText() == "Bounty")
  a.Settings.ui.search:SetText("godlike")
  check("settings search finds a call", a.Settings.ui.resultRows[1] and a.Settings.ui.resultRows[1].p:GetText():find("Streaks", 1, true) ~= nil)
  a.Settings.ui.search:SetText("")
  A.DSDDB.settings.uiScale = 130
  a.Settings.resetPage("general")
  check("reset this page", A.DSDDB.settings.uiScale == 100)
  a.Settings.open("general")
  -- German
  A.DSDDB.settings.lang = "de"
  a.UI.applySettings()
  for _, tab in ipairs(TABS) do a.UI.selectTab(tab) end
  check("German texts", a.UI.ui.tabs.board.label:GetText() == a.DE["Leaderboard"] and a.DE["Leaderboard"] ~= nil)
  A.DSDDB.settings.lang = "en"
  a.UI.applySettings()
  -- the map with your real data, every view
  a.UI.selectTab("map")
  local mp = a.UI.pages.map
  for v = 1, 2 do for per = 1, 4 do mp.state.view, mp.state.period = v, per mp:Refresh() end end
  mp:OpenZone(1424, 4)
  check("map: zone opens", mp.state.zone == 1424)
  mp.state.zone = nil
  a.UI.openFight(mine)
  check("fights: open a fight", a.UI.activeTab == "fights" and a.UI.pages.fights.sel == mine)
  a.UI.pages.fights.card.map:Click()
  check("fights: show on map", a.UI.activeTab == "map" and mp.state.zone == 1424)
  -- delete everything asks first
  a.UI.selectTab("settings")
  a.Settings.confirmDelete()
  check("delete asks", a.Settings.ui.confirm:IsShown())
  a.Settings.ui.confirm.no:Click()
  check("delete cancelled", not a.Settings.ui.confirm:IsShown() and next(A.DSDDB.records) ~= nil)
end

-- 3.0 data moves into 4.0: settings kept, look from the old skin, no first-start screen
do
  local D = M.newClient({ first = "Old", surname = "User" })
  D.DSDDB = { v = 3, welcomed = true, settings = { skin = "classic", volume = 50 }, records = {
    ["Old User-1"] = { id = "Old User-1", who = "Old User", kind = "K", t = D.time() - 100, foe = "Some Foe", fc = "MAGE", fl = 30, z = "Duskwood" } },
    friends = {}, chars = {} }
  local d = boot(D)
  check("migrate: look from the old skin", D.DSDDB.settings.look == "blizzard" and D.DSDDB.v == 4)
  check("migrate: settings kept", D.DSDDB.settings.volume == 50)
  check("migrate: no first start", D.DSDDB.settings.setupDone == true and not (d.UI.ui.first))
  check("migrate: old fights count", d.Stats.summary("Old User", "all").k == 1 and d.Stats.zoneOf(D.DSDDB.records["Old User-1"]) ~= nil)
end



-- 4.0.3: sharing when the game's friend list says "offline" by mistake, friends' fights on Fights and the map
do
  A.C_FriendList = { GetFriendInfo = function() return { connected = false } end }
  B.C_FriendList = A.C_FriendList
  local n0 = 0 for _ in pairs(B.DSDDB.records) do n0 = n0 + 1 end
  A.units.nameplate80 = { name = "List", surname = "Liar", level = 30, class = "MAGE", race = "Orc", guid = "Player-9-Liar", enemy = true }
  A.fire("NAME_PLATE_UNIT_ADDED", "nameplate80")
  A.fire("PARTY_KILL", "Player-1-Ember", "Player-9-Liar")
  M.advance(3)
  local got = false
  for _, r in pairs(B.DSDDB.records) do if r.foe == "List Liar" then got = true end end
  check("sync: friend list saying offline does not stop a live kill", got)
  A.C_FriendList, B.C_FriendList = nil, nil
  local st = a.Sync.status()
  check("sync: /dsd status lines", #st >= 2 and st[2]:find("Kara Stone", 1, true) ~= nil, st[2])
  A.SlashCmdList.DSD("status")
  -- Fights: everyone by default, then one friend, then only mine
  a.UI.selectTab("fights")
  local fp = a.UI.pages.fights
  fp.search:SetText("")
  fp.seg.buttons[1]:Click()
  local friends = false
  for _, r in ipairs(fp.rows) do if r:IsShown() and r.rec.who == "Kara Stone" then friends = true end end
  check("fights: friends' fights listed", friends)
  fp.who = "Kara Stone" fp:Refresh()
  check("fights: one friend", fp.rows[1]:IsShown() and fp.rows[1].rec.who == "Kara Stone")
  fp.who = "me" fp:Refresh()
  check("fights: only mine", fp.rows[1].rec.who == "Ember Brace")
  fp.who = "all" fp:Refresh()
  -- the map: in Friends, an opened zone has everyone's fights
  local mp = a.UI.pages.map
  a.UI.selectTab("map")
  mp.state.view, mp.state.period = 2, 4
  mp:OpenZone(1424, 4)
  mp.state.view = 2
  mp:Refresh()
  check("map: friends' zone opens", mp.state.zone == 1424)
  mp.state.zone, mp.state.view = nil, 1
end

-- 4.0.1 points: colour points, multi-kill chains multiplied once, grey limit, nemesis bonus, old fights 1 point
do
  local E = M.newClient({ first = "Pts", surname = "Test" })
  local t0 = E.time() - 3 * 86400
  local recs, n = {}, 0
  local function add(kind, fl, dt, foe, ml)
    n = n + 1
    local id = "Pts Friend-" .. n
    recs[id] = { id = id, who = "Pts Friend", kind = kind, t = t0 + dt, foe = foe or ("Foe " .. n), fc = "MAGE", fl = fl,
      ml = ml == false and nil or (ml or 30), z = "Duskwood" }
    return id
  end
  local red = add("K", 35, 0)                                   -- alone: 3
  local o1, o2 = add("K", 33, 1000), add("K", 34, 1010)          -- two orange: (2 + 2) x 1.5 = 6
  local g1, g2, g3 = add("K", 15, 2000), add("K", 15, 2010), add("K", 15, 2020)   -- three grey: 0.75 x 2 = 1.5
  local y1, y2, y3, y4 = add("K", 30, 3000), add("K", 31, 3015), add("K", 29, 3030), add("K", 28, 3040)  -- 4 x 1 x 3 = 12
  local gr = add("K", 26, 4000)                                 -- green: 0.5
  local brk1 = add("K", 30, 5000) add("D", 30, 5005, "Some One") local brk2 = add("K", 30, 5010)  -- a death breaks the chain
  local old = add("K", 30, 6000, nil, false)                    -- before 4.0.0: no level of yours, flat 1
  local skull = add("K", -1, 7000)                              -- "??": red
  for i = 1, 5 do add("D", 31, 8000 + i * 100, "Nem Foe") end
  local nem = add("K", 31, 9000, "Nem Foe")                     -- yellow 1 + nemesis 2
  -- grey limit: 4 quick greys on another day = 1 x 3 = 3, then more greys that day give nothing
  local c1 = add("K", 10, 86400) add("K", 10, 86405) add("K", 10, 86410) local c4 = add("K", 10, 86415)
  local c5 = add("K", 10, 86500)
  E.DSDDB = { v = 4, settings = { setupDone = true }, records = recs, friends = { ["pts friend"] = { name = "Pts Friend", added = 1 } }, chars = {} }
  local e = boot(E)
  local S = e.Stats
  local function pts(id) return S.info(recs[id]).pts end
  check("points: red alone 3", pts(red) == 3, pts(red))
  check("points: two orange 6", pts(o1) + pts(o2) == 6, pts(o1) + pts(o2))
  check("points: three grey 1.5", math.abs(pts(g1) + pts(g2) + pts(g3) - 1.5) < 1e-9, pts(g1) + pts(g2) + pts(g3))
  check("points: four yellow 12", pts(y1) + pts(y2) + pts(y3) + pts(y4) == 12)
  check("points: green 0.5", pts(gr) == 0.5)
  check("points: a death breaks the chain", pts(brk1) == 1 and pts(brk2) == 1, pts(brk1) .. "/" .. pts(brk2))
  check("points: old fight 1", pts(old) == 1)
  check("points: skull is red", pts(skull) == 3)
  check("points: nemesis +2", pts(nem) == 3 and S.info(recs[nem]).revenge)
  local day2 = pts(c1) + pts(recs["Pts Friend-" .. (tonumber(c1:match("%d+$")) + 1)].id) + pts(recs["Pts Friend-" .. (tonumber(c1:match("%d+$")) + 2)].id) + pts(c4)
  check("points: grey chain capped at 3", math.abs(day2 - 3) < 1e-9, day2)
  check("points: grey limit reached", pts(c5) == 0, pts(c5))
  check("points: text", S.ptsText(1.5) == "1.5" and S.ptsText(0.25) == "0.25" and S.ptsText(6) == "6" and S.ptsText(0.5) == "0.5")
  check("points: colours", S.conColor(35, 30) == "red" and S.conColor(33, 30) == "orange" and S.conColor(28, 30) == "yellow"
    and S.conColor(26, 30) == "green" and S.conColor(22, 30) == "grey" and S.conColor(30, nil) == nil)
  local total = S.summary("Pts Friend", "all").pts
  check("points: total", math.abs(total - (3 + 6 + 1.5 + 12 + 0.5 + 2 + 1 + 3 + 3 + 3)) < 1e-9, total)
  -- friends' streak over days, the All time board, the fight card
  check("streak: over days", e.Core.currentStreaks()["Pts Friend"] == 6, e.Core.currentStreaks()["Pts Friend"])
  e.UI.show(true)
  e.UI.selectTab("board")
  e.UI.pages.board.seg.buttons[2]:Click()
  check("all time board", e.UI.pages.board.allTime:IsShown() and e.UI.pages.board.allTime.rows[1].data.cells.pts[1] == S.ptsText(total), e.UI.pages.board.allTime.rows[1].data.cells.pts[1])
  local at = e.UI.pages.board.allTime
  local okCols, x = true, 0
  for _, c in ipairs(at.cols) do
    if c._x ~= x or c._w < c._need then okCols = false end
    x = x + c._w
  end
  check("table: columns line up and fit their titles", okCols)
  for i = 1, 3 do e.UI.pages.board.seg.buttons[i]:Click() end
  e.UI.openFight(recs[o2])
  a.UI.selectTab("home")
  local row1 = a.UI.pages.home.table.rows[1]
  check("home: streak column", row1 and row1.data.cells.st ~= nil and a.UI.ui.side.streak.v:GetText() ~= nil)
end

-- 4.1.0: trophies tab, earned dates, sets, maximize, map marks, small fixes
do
  local Tr = a.Trophies
  local d = Tr.db()
  check("trophies: set 1 is not new, set 2 is", not Tr.isNew(Tr.BY_ID.king) and Tr.isNew(Tr.BY_ID.hattrick))
  d.ready, d.earned = nil, {}     -- as on the first login with 4.1.0
  Tr.check(true)
  check("trophies: first scan dates old ones 'before'", d.ready == true)
  local anyOld = false
  for _, v in pairs(d.earned["Ember Brace"] or {}) do if v == 0 then anyOld = true end end
  check("trophies: something earned before 4.1.0", anyOld)
  -- a new goal reached after the first scan gets today's date and waits for a quiet moment to pop up
  d.earned["Ember Brace"].revenge = nil
  local P = a.Stats.person("Ember Brace")
  local oldRev = P.revenge
  P.revenge = 1
  local fresh = Tr.check(true)
  local got = false
  for _, t in ipairs(fresh) do if t.id == "revenge" then got = true end end
  check("trophies: newly earned has a date", got and (d.earned["Ember Brace"].revenge or 0) > 0)
  P.revenge = oldRev
  a.Core.run.lastKillAt = nil
  Tr.waiting = { Tr.BY_ID.revenge }
  Tr.flush()
  local seenPop = false
  for _ = 1, 40 do M.advance(0.1) if A.DSDPopup and A.DSDPopup:IsShown() and A.DSDPopup.title:GetText() == "Trophy earned!" then seenPop = true break end end
  check("trophies: popup when earned", seenPop)
  M.advance(10)
  check("trophies: earned stays earned", Tr.state(Tr.BY_ID.revenge, "Ember Brace").have == true)
  -- cups remember who held them
  local h = Tr.holder(Tr.BY_ID.teamplayer)
  check("trophies: cup holder remembered", h and d.held.teamplayer and d.held.teamplayer[h.who] ~= nil)
  -- a fresh trophy ignores fights from before its set
  local from = Tr.SET2_FROM
  Tr.SET2_FROM = 0
  local withOld = Tr.state(Tr.BY_ID.hattrick, "Ember Brace").cur
  Tr.SET2_FROM = A.time() + 86400
  check("trophies: fresh trophy starts at zero", Tr.state(Tr.BY_ID.hattrick, "Ember Brace").cur == 0 and withOld > 0, withOld)
  Tr.SET2_FROM = from
  check("trophies: missing text", Tr.missing(Tr.BY_ID.thousand, "Ember Brace"):find("more to go", 1, true) ~= nil)
  check("trophies: cup text", type(Tr.missing(Tr.BY_ID.king, "Kara Stone")) == "string")
  -- the tab
  a.UI.selectTab("trophies")
  local tp = a.UI.pages.trophies
  check("trophies tab open", tp:IsShown() and a.UI.activeTab == "trophies")
  local shown = 0
  for _, c in ipairs(tp.cards) do if c:IsShown() then shown = shown + 1 end end
  check("trophies tab: every card", shown == #Tr.LIST, shown)
  check("trophies tab: total", tp.top.t:GetText():find(tostring(#Tr.LIST), 1, true) ~= nil, tp.top.t:GetText())
  local c1 = tp.cards[1]
  local tt, tx = c1.tipTitle(c1)
  check("trophies tab: card tooltip", tt == "King of the week" and tx:find("Yours", 1, true) ~= nil, tx)
  tp.cards[6]:Click()
  check("trophies tab: detail", tp.sel == tp.cards[6].trophy.id and tp.detail.rows[1]:IsShown() and tp.detail.rows[2]:IsShown())
  tp.seg.buttons[3]:Click()
  local s2 = 0
  for _, c in ipairs(tp.cards) do if c:IsShown() then s2 = s2 + 1 end end
  check("trophies tab: one set", s2 == 5, s2)
  tp.seg.buttons[1]:Click()
  check("trophies tab label says new", a.UI.ui.tabs.trophies.label:GetText():find("new", 1, true) ~= nil)
  Tr.markSeen() a.UI.refreshTabs()
  check("trophies: seen, no longer new", Tr.newCount() == 0 and a.UI.ui.tabs.trophies.label:GetText() == "Trophies")
  A.SlashCmdList.DSD("trophies")
  check("/dsd trophies", a.UI.activeTab == "trophies")
  -- maximize
  A.UIParent:SetSize(1920, 1080)
  a.UI.ui.maxBtn:Click()
  check("maximize: big window", A.DSDDB.settings.maximized == true and a.UI.W > 900 and a.UI.ui.frame:GetWidth() == a.UI.W, a.UI.W)
  a.UI.selectTab("home")
  check("maximize: more rows on Home", a.UI.pages.home.nRows > 3 and a.UI.pages.home.nFriends > 5, a.UI.pages.home.nRows)
  a.UI.ui.maxBtn:Click()
  check("maximize: back to normal", A.DSDDB.settings.maximized == false and a.UI.W == 900 and a.UI.ui.frame:GetWidth() == 900)
  -- map marks: hover and click
  local mp = a.UI.pages.map
  a.UI.selectTab("map")
  mp:OpenZone(1424, 4)
  mp:Refresh()
  local mk
  for _, m in ipairs(mp.marks) do if m:IsShown() then mk = m break end end
  check("map: a mark you can click", mk ~= nil and mk.recs and #mk.recs >= 1)
  if mk then
    mk:GetScript("OnEnter")(mk)
    mk:GetScript("OnLeave")(mk)
    local r = mk.recs[1]
    if #mk.recs == 1 then
      mk:Click()
      check("map: click opens the fight", a.UI.activeTab == "fights" and a.UI.pages.fights.sel == r)
    else
      mk:Click()
      check("map: overlapping marks open a picker", mp.picker:IsShown())
      mp.picker.rows[1]:Click()
      check("map: picker opens the fight", a.UI.activeTab == "fights" and a.UI.pages.fights.sel == mk.recs[1])
    end
  end
  -- two fights on one spot share one mark
  a.UI.selectTab("map")
  local mine = nil
  for _, r in pairs(A.DSDDB.records) do if r.m == 1424 and r.who == "Ember Brace" then mine = r break end end
  local twin = {}
  for k, v in pairs(mine) do twin[k] = v end
  twin.id = "Ember Brace-twin" twin.t = mine.t + 1
  A.DSDDB.records[twin.id] = twin
  a.Stats.invalidate()
  mp:OpenZone(1424, 4) mp:Refresh()
  local shared
  for _, m in ipairs(mp.marks) do
    if m:IsShown() then for _, r in ipairs(m.recs) do if r.id == twin.id then shared = m end end end
  end
  check("map: fights on one spot share a mark", shared and #shared.recs >= 2)
  if shared then
    shared:Click()
    check("map: picker", mp.picker:IsShown())
    mp.picker.rows[1]:Click()
    check("map: picker opens the fight", a.UI.activeTab == "fights" and a.UI.pages.fights.sel == shared.recs[1])
  end
  A.DSDDB.records[twin.id] = nil
  a.Stats.invalidate()
  mp.state.zone = nil
  -- small fixes
  a.UI.selectTab("friends")
  a.UI.showProfile("Kara Stone")
  local ft = a.UI.pages.friends.table
  local sum = 0
  for _, c in ipairs(ft.cols) do sum = sum + (c.width or 0) end
  check("friends table fits with the profile open", sum <= a.UI.pageWidth() - 28, sum .. " > " .. (a.UI.pageWidth() - 28))
  -- the About page and the suite line (5.0.0)
  local Suite = a.Suite
  a.Settings.open("about")
  local ab = a.Settings.ui.contents.about
  check("about page opens", a.UI.activeTab == "settings" and ab and ab:IsShown())
  check("about: version and suite line", ab.version:GetText():find("5.0.0", 1, true) and ab.suite:GetText() == "Part of WASD AddOn Suite by 3mbr4ce")
  local keys = {}
  for i, r in ipairs(ab.addons) do keys[i] = r.name:GetText():sub(1, 3) end
  check("about: all four addons", table.concat(keys, " ") == "AWA DSD DWD WSW", table.concat(keys, " "))
  check("about: AI note at the bottom", ab.ai:GetText() == Suite.text("ai", "en"))
  ab.links[1].box:SetText("changed")
  local function clean(s) s = tostring(s):lower() return not (s:find("ko%-?fi") or s:find("coffee") or s:find("kaffee") or s:find("donat") or s:find("spende")) end
  local ok = true
  for _, l in ipairs(Suite.LINKS) do ok = ok and clean(l.url) end
  for _, lang in ipairs({ "en", "de" }) do
    for _, text in pairs(Suite.TEXT[lang]) do ok = ok and clean(text) end
    ok = ok and clean(Suite.story("DSD", lang))
  end
  check("no donation in the game", ok)
  A.DSDDB.settings.lang = "de"
  a.UI.refresh()
  check("German about page", ab.suite:GetText() == "Teil der WASD AddOn Suite von 3mbr4ce" and ab.paras[2]:GetText() == Suite.story("DSD", "de"))
  a.Settings.open("general")
  a.Settings.ui.suite:Click()
  check("suite line opens the about page", a.Settings.ui.page.current == "about" and a.Settings.ui.suite.label:GetText():find("^Teil der") ~= nil)
  a.UI.selectTab("trophies")
  check("German trophies tab", a.UI.pages.trophies.title:GetText() == "Trophäen" and a.UI.ui.tabs.trophies.label:GetText() == "Trophäen")
  A.DSDDB.settings.lang = "en"
  a.UI.refresh()
end

-- the game's Options > AddOns page
check("options page registered", A.optionsCategory ~= nil and A.optionsPanel ~= nil)
A.optionsPanel:Show()
A.optionsPanel:GetScript("OnShow")(A.optionsPanel)
check("options page built", A.optionsPanel.built == true)
A.SlashCmdList.DSD("about")
check("/dsd about opens the About page in DSD", A.DSDMainFrame:IsShown() and a.Settings.ui.page.current == "about")
a.Settings.open("general")
A.optionsPanel.open:Click()
check("the options button opens the About page", a.Settings.ui.page.current == "about")
check("options page has the suite line", A.optionsPanel.suite:GetText() == "Part of WASD AddOn Suite by 3mbr4ce")
-- a first start follows the game's language, a saved choice stays
do
  local G = M.newClient({ first = "Erika", surname = "Muster" })
  G.GetLocale = function() return "deDE" end
  local g = M.load(G, DIR)
  G.fire("ADDON_LOADED", "DSD")
  check("first start in German", g.lang() == "de")
  G.DSDDB = { v = 4, settings = { lang = "en" } }
  G.fire("ADDON_LOADED", "DSD")
  check("a saved language stays", g.lang() == "en")
end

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
