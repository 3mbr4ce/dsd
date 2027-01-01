-- DSD: Deal Some Death
-- World PvP tracker for WoW: Forever (Interface 16001): your kills, deaths and assists out in the world, a
-- DotA-style announcer with popups, a hex map of your zones (after Grudgekeeper's War Map, MIT), points, trophies
-- and a weekly leaderboard with your friends, shared over hidden addon whispers. /dsd
-- Files: DSD_Locale (English / German), Suite (texts shared by the WASD AddOn Suite),
--        DSD_Theme (looks and parts), DSD_Core (data, detection, streaks),
--        DSD_HexData + DSD_ZoneArt (Grudgekeeper's map data), DSD_Stats (points, zones), DSD_Trophies (the collection), DSD_Sync (friends),
--        DSD_Announce (popups, sounds), DSD_Demo (sample data), DSD_Map, DSD_Settings, DSD_UI and DSD_TrophyTab (the window),
--        DSD_Options (the game's Options > AddOns page), this file (start, slash commands).
local ADDON, DSD = ...
local Core, UI, Announce = DSD.Core, DSD.UI, DSD.Announce
local L = function(...) return DSD.L(...) end

local function help()
  UI.say("DSD " .. DSD.VERSION .. " - " .. DSD.TAGLINE)
  UI.say(L("/dsd  open or close DSD"))
  UI.say(L("/dsd add First Last  add a friend   /dsd remove First Last  remove one"))
  UI.say("/dsd home  /dsd map  /dsd fights  /dsd board  /dsd trophies  /dsd friends  /dsd settings")
  UI.say(L("/dsd add-fight  add a fight by hand   /dsd sync  ask your friends again"))
  UI.say(L("/dsd test  a pretend kill   /dsd sounds  every voice line   /dsd files  look for your own sound files"))
  UI.say(L("/dsd demo  sample data on or off   /dsd about  credits and links"))
  UI.say(L("/dsd status  how sharing with each friend is doing"))
end

local TABS = { home = "home", dashboard = "home", highlights = "home", map = "map", heatmap = "map", fights = "fights",
  board = "board", leaderboard = "board", trophies = "trophies", trophy = "trophies", friends = "friends", settings = "settings",
  options = "settings", config = "settings" }

SLASH_DSD1 = "/dsd"
SlashCmdList.DSD = function(msg)
  msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local cmd, rest = msg:match("^(%S*)%s*(.-)$")
  cmd = (cmd or ""):lower()
  if cmd == "" then UI.show()
  elseif cmd == "add" then
    local ok, text = Core.addFriend(rest ~= "" and rest or Core.unitName("target"))
    UI.say(text)
    UI.refresh()
  elseif cmd == "remove" or cmd == "del" then
    if Core.friend(rest) then
      local ok, why = Core.removeFriend(rest)
      UI.say(ok and L("%s removed.", rest) or why) UI.refresh()
    else UI.say(L("No friend named %s.", rest)) end
  elseif TABS[cmd] then
    UI.show(true)
    if TABS[cmd] == "settings" and DSD.Settings then DSD.Settings.open("general") else UI.selectTab(TABS[cmd]) end
  elseif cmd == "add-fight" or cmd == "manual" then
    UI.show(true) UI.openManual()
  elseif cmd == "demo" then
    DSD.Demo.set(not DSD.Demo.on)
    UI.say(DSD.Demo.on and L("Sample data on: made-up fights and friends. Your real data is safe and still counts.")
      or L("Sample data off: your real data is back."))
  elseif cmd == "sync" then
    DSD.Sync.forceAll() UI.say(L("Asking your friends for their kills and stats."))
  elseif cmd == "status" then
    for _, line in ipairs(DSD.Sync.status()) do UI.say(line) end
  elseif cmd == "about" then UI.show(true) DSD.Settings.open("about")
  elseif cmd == "test" then Announce.testNext()
  elseif cmd == "sounds" then Announce.testAll()
  elseif cmd == "files" then
    local files = Announce.scanCustom()
    local names = {}
    for _, f in ipairs(files) do names[#names + 1] = f.file:match("[^\\]+$") end
    UI.say(#files > 0 and L("Own sound files found: %s", table.concat(names, ", "))
      or L("No own sound files found. New files show only after a full restart of the game."))
    UI.refresh()
  elseif cmd == "reset-window" then
    Core.S().pos = nil
    if UI.ui.frame then UI.ui.frame:ClearAllPoints() UI.ui.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40) end
  elseif cmd == "debug" then DSD.debug = not DSD.debug UI.say("debug " .. (DSD.debug and "on" or "off"))
  else help() end
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event, name)
  if event == "ADDON_LOADED" and name == ADDON then
    Core.initDB()
  elseif event == "PLAYER_LOGIN" then
    Core.updateSelf()
    for _, n in ipairs(Core.cleanOwnFriends()) do
      UI.say(L("%s is one of your own characters, so it is no longer on your friend list. Your characters share their data.", n))
    end
    Announce.scanCustom()
    UI.create()
    UI.applySettings()
    Core.start()
    DSD.Sync.start()
    DSD.Options.register()
    DSD.Trophies.init()
    -- first start: three quick choices
    if not Core.S().setupDone then
      UI.show(true)
    end
  end
end)

-- addon compartment (the addons button by the minimap)
function DSD_OnAddonCompartmentClick() UI.show() end
