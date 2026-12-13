-- DSD: Deal Some Death
-- World PvP tracker for WoW: Forever (Interface 16001): your kills, deaths and assists out in the world, who was in
-- the fight (1v1 or rumble), DotA-style multi-kill and kill-streak announcer with popups, and your friends' kills and
-- stats over hidden addon whispers. /dsd
-- Files: DSD_Style (looks, from DWD), DSD_Widgets (from DWD), DSD_Core (data, detection, streaks),
--        DSD_Sync (friends), DSD_Announce (popups, sounds), DSD_UI (window, minimap), this file (start, slash).
local ADDON, DSD = ...
local Core, UI, Announce = DSD.Core, DSD.UI, DSD.Announce

local function help()
  UI.say("DSD " .. DSD.VERSION .. " — " .. DSD.TAGLINE)
  UI.say("/dsd  open or close the dashboard")
  UI.say("/dsd add First Last  add a friend's character   ·   /dsd remove First Last")
  UI.say("/dsd friends  ·  /dsd fights  ·  /dsd highlights  ·  /dsd settings  ·  /dsd sync")
  UI.say("/dsd about  DSD's page in the game's Options > AddOns")
  UI.say("/dsd test  next pretend kill (announcer)   ·   /dsd sounds  play every voice line")
  UI.say("/dsd demo  demo mode on or off (made-up data, display only)")
end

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
      UI.say(ok and (rest .. " removed.") or why) UI.refresh()
    else UI.say("No friend named " .. rest .. ".") end
  elseif cmd == "friends" or cmd == "fights" or cmd == "settings" or cmd == "dashboard"
      or cmd == "highlights" then
    UI.show(true) UI.selectTab(cmd)
  elseif cmd == "demo" then
    DSD.Demo.set(not DSD.Demo.on)
    UI.say(DSD.Demo.on and "Demo mode on (made-up data, display only). /dsd demo again to switch it off."
      or "Demo mode off: your real data is back.")
  elseif cmd == "sync" then
    DSD.Sync.forceAll() UI.say("Asking your friends for their kills and stats.")
  elseif cmd == "about" or cmd == "options" then DSD.Options.open()
  elseif cmd == "test" then Announce.testNext()
  elseif cmd == "sounds" then Announce.testAll()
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
    for _, name in ipairs(Core.cleanOwnFriends()) do
      UI.say(name .. " is one of your own characters, so it is no longer on your friend list. It still shows on "
        .. "the dashboard: your characters share their data.")
    end
    UI.create()
    UI.applySettings()
    Core.start()
    DSD.Sync.start()
    DSD.Options.register()
    -- first start: open the (empty) dashboard so the Add Friend button is right there
    if not DSDDB.welcomed then
      DSDDB.welcomed = true
      UI.show(true)
      UI.selectTab("dashboard")
      UI.say("Welcome! Add your friends' characters with \"+ Add Friend\". Type /dsd any time.")
    end
  end
end)

-- addon compartment (the addons button by the minimap)
function DSD_OnAddonCompartmentClick() UI.show() end
