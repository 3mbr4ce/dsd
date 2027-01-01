-- DSD: Deal Some Death - the window (4.0.0), as agreed in the prototype: a top bar with Profile | Home, Map, Fights,
-- Leaderboard, Friends ... Settings, the profile on the left, and one page at a time. Every page starts with a gold
-- title and one dim line that says what it is for; anything not obvious has a tooltip. The first start asks three
-- quick things (language, how much DSD should say, a first friend) and is done.
-- The Map tab lives in DSD_Map.lua, the Settings tab in DSD_Settings.lua, the parts in DSD_Theme.lua.
local ADDON, DSD = ...
local Core, Stats, T = DSD.Core, DSD.Stats, DSD.Theme
local L = function(...) return DSD.L(...) end

local UI = DSD.UI or {}
DSD.UI = UI
local ui = {}
UI.ui = ui
UI.MEDIA = T.MEDIA
UI.W, UI.H = 900, 560
UI.SIDE_W = 196
UI.TOP_H = 46
UI.pages = {}
UI.activeTab = "home"

----------------------------------------------------------------------------------------------------
-- Small helpers
----------------------------------------------------------------------------------------------------

function UI.say(msg)
  local f = DEFAULT_CHAT_FRAME
  if f then f:AddMessage("|cffffd100DSD:|r " .. L(tostring(msg))) end
end

function UI.ago(t)
  if not t then return "-" end
  local d = time() - t
  if d < 0 then d = 0 end
  if d < 60 then return L("just now") end
  if d < 3600 then return L("%d min ago", math.floor(d / 60)) end
  local today = Stats.since("today")
  if t >= today then return L("%d h ago", math.floor(d / 3600)) end
  if t >= today - 86400 then return L("Yesterday") end
  if d < 86400 * 7 then return L("%d days ago", math.floor(d / 86400)) end
  return date("%d.%m.%Y", t)
end

function UI.dayTitle(t)
  local today = Stats.since("today")
  if t >= today then return L("Today") end
  if t >= today - 86400 then return L("Yesterday") end
  return date("%d.%m.%Y", t)
end

local function classOf(who) local c = DSDDB.chars[who] return c and c.class end
UI.classOf = classOf

-- the character the sidebar shows (you, or the friend you clicked)
function UI.profileName() return ui.prof or Core.me() end

function UI.savePosition()
  if not ui.frame then return end
  local p, _, rp, x, y = ui.frame:GetPoint()
  Core.S().pos = { p = p, rp = rp, x = x, y = y }
end

----------------------------------------------------------------------------------------------------
-- The window
----------------------------------------------------------------------------------------------------

local TABS = { { "home", "Home" }, { "map", "Map" }, { "fights", "Fights" }, { "board", "Leaderboard" }, { "trophies", "Trophies" }, { "friends", "Friends" } }
UI.TABS = TABS

local function tabButton(parent, text, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetHeight(UI.TOP_H - 1)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  b.line = b:CreateTexture(nil, "ARTWORK")
  b.line:SetHeight(2)
  b.line:SetPoint("BOTTOMLEFT") b.line:SetPoint("BOTTOMRIGHT")
  b.label = T.text(b, 13.5, "dim", "CENTER")
  b.label:SetPoint("CENTER", 0, 0)
  b.hl = T.hover(b)
  b.hl:SetAllPoints()
  b.on = false
  function b:SetOn(on)
    self.on = on
    if on then T.solid(self.bg, "hov") T.solid(self.line, "gold") self.line:Show() T.setColor(self.label, "gold")
    else self.bg:SetColorTexture(0, 0, 0, 0) self.line:Hide() T.setColor(self.label, "dim") end
    if self.icon then local c = T.C(on and "gold" or "dim") self.icon:SetVertexColor(c[1], c[2], c[3], 1) end
  end
  function b:SetLabel(t)
    self.label:SetText(t)
    self:SetWidth(math.floor((self.label:GetStringWidth() or 40) + 26 + (self.icon and 20 or 0)))
  end
  b:SetScript("OnClick", function() onClick() end)
  T.paint(function() b:SetOn(b.on) end)
  b:SetLabel(text)
  return b
end

function UI.create()
  if ui.frame then return end
  local f = CreateFrame("Frame", "DSDMainFrame", UIParent)
  ui.frame = f
  f:SetSize(UI.W, UI.H)
  f:SetFrameStrata("HIGH")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:Hide()
  f.bg = f:CreateTexture(nil, "BACKGROUND")
  f.bg:SetAllPoints()
  T.paint(function() T.solid(f.bg, "win") end)
  T.border(f, "edge")
  f.shadow = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  f.shadow:SetPoint("TOPLEFT", -6, 6) f.shadow:SetPoint("BOTTOMRIGHT", 6, -10)
  f.shadow:SetColorTexture(0, 0, 0, 0.45)
  if UISpecialFrames then table.insert(UISpecialFrames, "DSDMainFrame") end
  local pos = Core.S().pos
  if type(pos) == "table" and pos.p then f:SetPoint(pos.p, UIParent, pos.rp or pos.p, pos.x or 0, pos.y or 0)
  else f:SetPoint("CENTER", UIParent, "CENTER", 0, 40) end
  f:SetScript("OnHide", function() T.closeMenu() if DSD.Announce and DSD.Announce.moving then DSD.Announce.lock() end end)

  -- the top bar
  local top = CreateFrame("Frame", nil, f)
  ui.top = top
  top:SetPoint("TOPLEFT", 1, -1) top:SetPoint("TOPRIGHT", -1, -1)
  top:SetHeight(UI.TOP_H)
  top.bg = top:CreateTexture(nil, "BACKGROUND")
  top.bg:SetAllPoints()
  top.line = top:CreateTexture(nil, "BORDER")
  top.line:SetHeight(1) top.line:SetPoint("BOTTOMLEFT") top.line:SetPoint("BOTTOMRIGHT")
  T.paint(function() T.solid(top.bg, "head") T.solid(top.line, "line") end)
  top:EnableMouse(true)
  top:RegisterForDrag("LeftButton")
  top:SetScript("OnDragStart", function() if not Core.S().maximized then f:StartMoving() end end)
  top:SetScript("OnDragStop", function() f:StopMovingOrSizing() if not Core.S().maximized then UI.savePosition() end end)
  local logo = top:CreateTexture(nil, "ARTWORK")
  logo:SetTexture(UI.MEDIA .. "Logo")
  logo:SetSize(32, 32)
  logo:SetPoint("LEFT", 8, 0)

  ui.profBtn = tabButton(top, "", function() UI.toggleSide() end)
  ui.profBtn.icon = ui.profBtn:CreateTexture(nil, "ARTWORK")
  ui.profBtn.icon:SetTexture(UI.MEDIA .. "person")
  ui.profBtn.icon:SetSize(14, 14)
  ui.profBtn.label:ClearAllPoints()
  ui.profBtn.label:SetPoint("CENTER", 9, 0)
  ui.profBtn.icon:SetPoint("RIGHT", ui.profBtn.label, "LEFT", -6, 0)
  ui.profBtn:SetPoint("LEFT", logo, "RIGHT", 8, 0)
  T.tip(ui.profBtn, function() return L("My profile"), L("Show or hide your profile on the left.") end)
  ui.sep = top:CreateTexture(nil, "ARTWORK")
  ui.sep:SetSize(1, 26)
  ui.sep:SetPoint("LEFT", ui.profBtn, "RIGHT", 6, 0)
  T.paint(function() T.solid(ui.sep, "line") end)

  ui.tabs = {}
  local prev
  for i, t in ipairs(TABS) do
    local b = tabButton(top, t[2], function() UI.selectTab(t[1]) end)
    b.key = t[1]
    if i == 1 then b:SetPoint("LEFT", ui.sep, "RIGHT", 6, 0) else b:SetPoint("LEFT", prev, "RIGHT", 0, 0) end
    ui.tabs[t[1]] = b
    prev = b
  end
  ui.close = T.closeButton(top, 22)
  ui.close:SetPoint("RIGHT", -10, 0)
  ui.close.onClick = function() f:Hide() end
  T.tip(ui.close, function() return L("Close"), L("Open again with the minimap button or /dsd.") end)
  ui.maxBtn = T.maxButton(top, 22)
  ui.maxBtn:SetPoint("RIGHT", ui.close, "LEFT", -6, 0)
  ui.maxBtn.onClick = function() UI.setMaximized(not Core.S().maximized) end
  T.tip(ui.maxBtn, function()
    if Core.S().maximized then return L("Normal size"), L("Back to the normal window.") end
    return L("Maximize"), L("A big window: more room for the map, bigger text and more rows everywhere.")
  end)
  ui.tabs.settings = tabButton(top, "Settings", function() UI.selectTab("settings") end)
  ui.tabs.settings:SetPoint("RIGHT", ui.maxBtn, "LEFT", -8, 0)

  -- the body: the profile on the left, the page beside it
  local body = CreateFrame("Frame", nil, f)
  ui.body = body
  body:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0)
  body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  UI.buildSide()
  ui.pageArea = CreateFrame("Frame", nil, body)

  -- the pages
  for _, t in ipairs({ "home", "map", "fights", "board", "trophies", "friends", "settings", "first" }) do
    local p = CreateFrame("Frame", nil, ui.pageArea)
    p:SetAllPoints()
    p:Hide()
    UI.pages[t] = p
  end
  UI.buildHome(UI.pages.home)
  DSD.Map.build(UI.pages.map, UI)
  UI.buildFights(UI.pages.fights)
  UI.buildBoard(UI.pages.board)
  UI.buildTrophies(UI.pages.trophies)
  UI.buildFriends(UI.pages.friends)
  if DSD.Settings then DSD.Settings.build(UI.pages.settings, UI) end
  UI.buildFirst(UI.pages.first)
  UI.buildManual()
  UI.buildMinimap()

  Core.onChange(function() UI.refresh() end)
  UI.applySettings()
  UI.layout()
end

-- the profile shows on Home by default, and wherever you switch it on
local sideOn = { home = true }
function UI.sideShown() return ui.frame and not ui.first and sideOn[UI.activeTab] == true end

function UI.toggleSide()
  if ui.first then return end
  sideOn[UI.activeTab] = not sideOn[UI.activeTab]
  if not sideOn[UI.activeTab] then ui.prof = nil end
  UI.layout()
  UI.refresh()
end

-- show a character's profile in the sidebar (a click on a name)
function UI.showProfile(name)
  ui.prof = (name and name ~= Core.me()) and name or nil
  sideOn[UI.activeTab] = true
  UI.layout()
  UI.refresh()
end

function UI.layout()
  if not ui.frame then return end
  local side = UI.sideShown()
  ui.side:SetShown(side and true or false)
  ui.pageArea:ClearAllPoints()
  ui.pageArea:SetPoint("TOPLEFT", ui.body, "TOPLEFT", side and UI.SIDE_W or 0, 0)
  ui.pageArea:SetPoint("BOTTOMRIGHT", ui.body, "BOTTOMRIGHT", 0, 0)
  ui.profBtn:SetOn(side and true or false)
  for key, b in pairs(ui.tabs) do b:SetOn(key == UI.activeTab and not ui.first) end
  local first = ui.first and true or false
  ui.profBtn:SetShown(not first)
  ui.sep:SetShown(not first)
  for _, b in pairs(ui.tabs) do b:SetShown(not first) end
end

function UI.pageWidth() return UI.W - 2 - (UI.sideShown() and UI.SIDE_W or 0) end

function UI.selectTab(name)
  if name == "dashboard" or name == "highlights" then name = "home" end
  if not UI.pages[name] or name == "first" then return end
  if ui.first then return end
  T.closeMenu()
  UI.activeTab = name
  if name ~= "home" and name ~= "friends" and name ~= "trophies" then ui.prof = nil end
  for key, p in pairs(UI.pages) do p:SetShown(key == name) end
  UI.layout()
  UI.refresh()
end

function UI.show(v)
  if not ui.frame then UI.create() end
  local f = ui.frame
  if v == nil then v = not f:IsShown() end
  if v then
    f:Show()
    if not Core.S().setupDone then UI.startFirst() else UI.selectTab(UI.activeTab) end
  else
    f:Hide()
  end
end

-- the tab labels; Trophies shows how many trophies are new to you
function UI.refreshTabs()
  if not ui.tabs then return end
  for _, t in ipairs(TABS) do
    local label = L(t[2])
    if t[1] == "trophies" and DSD.Trophies then
      local n = DSD.Trophies.newCount()
      if n > 0 then label = label .. " " .. T.color(L("+%d new", n), "gold") end
    end
    ui.tabs[t[1]]:SetLabel(label)
  end
  ui.tabs.settings:SetLabel(L("Settings"))
end

----------------------------------------------------------------------------------------------------
-- Maximize: the whole window becomes big (most of the extra room goes to the map, whose box stretches), with a
-- slightly bigger scale so the text grows too. A second click goes back; DSD remembers the choice.
----------------------------------------------------------------------------------------------------

UI.NORMAL_W, UI.NORMAL_H = UI.W, UI.H
UI.MAX_TEXT = 1.12      -- text and parts grow by this much in the big window

function UI.baseScale()
  return math.max(0.6, math.min(1.5, (Core.S().uiScale or 100) / 100))
end

-- the big window's scale and size, in the window's own units, fitted to the screen
function UI.maxGeometry()
  local base = UI.baseScale()
  local sw, sh = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
  if sw < 400 or sh < 300 then sw, sh = 1920, 1080 end
  local fitW, fitH = sw * 0.96, sh * 0.92
  local sc = base * UI.MAX_TEXT
  -- never bigger than the screen at the normal size
  sc = math.min(sc, fitW / UI.NORMAL_W, fitH / UI.NORMAL_H)
  sc = math.max(sc, math.min(base, fitW / UI.NORMAL_W, fitH / UI.NORMAL_H))
  local w = math.max(UI.NORMAL_W, math.floor(fitW / sc))
  local h = math.max(UI.NORMAL_H, math.floor(fitH / sc))
  return sc, w, h
end

function UI.applySize()
  local f = ui.frame
  if not f then return end
  local s = Core.S()
  if s.maximized then
    local sc, w, h = UI.maxGeometry()
    UI.W, UI.H = w, h
    f:SetScale(sc)
    f:SetSize(w, h)
    f:ClearAllPoints()
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  else
    UI.W, UI.H = UI.NORMAL_W, UI.NORMAL_H
    f:SetScale(UI.baseScale())
    f:SetSize(UI.W, UI.H)
    f:ClearAllPoints()
    local pos = s.pos
    if type(pos) == "table" and pos.p then f:SetPoint(pos.p, UIParent, pos.rp or pos.p, pos.x or 0, pos.y or 0)
    else f:SetPoint("CENTER", UIParent, "CENTER", 0, 40) end
  end
  if ui.maxBtn then ui.maxBtn:SetMax(s.maximized and true or false) end
end

function UI.setMaximized(on)
  Core.S().maximized = on and true or false
  T.closeMenu()
  UI.applySize()
  UI.layout()
  UI.refresh()
end

local refreshing = false
function UI.refresh()
  if not ui.frame or not ui.frame:IsShown() or refreshing then return end
  refreshing = true
  local ok, err = pcall(function()
    for _, b in ipairs({ ui.profBtn }) do b:SetLabel(L("Profile")) end
    UI.refreshTabs()
    if UI.sideShown() then UI.refreshSide() end
    local p = UI.pages[ui.first and "first" or UI.activeTab]
    if p and p.Refresh then p:Refresh() end
  end)
  refreshing = false
  if not ok and DSD.debug then print("DSD UI error: " .. tostring(err)) end
end

function UI.applySettings()
  local s = Core.S()
  T.setLook(s.look or "modern")
  if ui.frame then UI.applySize() end
  UI.applyMinimap()
  UI.refresh()
end

----------------------------------------------------------------------------------------------------
-- The profile (sidebar)
----------------------------------------------------------------------------------------------------

local POINTS_TIP = "Red enemy 3, orange 2, yellow 1, green 0.5, grey 0.25. Kills within 18 seconds of each other add up and multiply: double x1.5, triple x2, four or more x3. Grey kills give at most 3 points a day. Your nemesis gives 2 extra. Fights from before 4.0.0 count 1 point."
UI.POINTS_TIP = POINTS_TIP

function UI.buildSide()
  local s = CreateFrame("Frame", nil, ui.body)
  ui.side = s
  s:SetPoint("TOPLEFT") s:SetPoint("BOTTOMLEFT")
  s:SetWidth(UI.SIDE_W)
  s.bg = s:CreateTexture(nil, "BACKGROUND")
  s.bg:SetAllPoints()
  s.edge = s:CreateTexture(nil, "BORDER")
  s.edge:SetWidth(1) s.edge:SetPoint("TOPRIGHT") s.edge:SetPoint("BOTTOMRIGHT")
  T.paint(function() T.solid(s.bg, "well") T.solid(s.edge, "line") end)
  local X = 12
  -- portrait: yours from the game, a friend's class icon
  s.ring = s:CreateTexture(nil, "ARTWORK", nil, 0)
  s.ring:SetTexture(UI.MEDIA .. "circle")
  s.ring:SetSize(50, 50)
  s.ring:SetPoint("TOPLEFT", X - 2, -10)
  s.ring:SetVertexColor(0.65, 0.54, 0.29, 1)
  s.port = s:CreateTexture(nil, "ARTWORK", nil, 1)
  s.port:SetSize(44, 44)
  s.port:SetPoint("CENTER", s.ring, "CENTER", 0, 0)
  if s.CreateMaskTexture then
    local m = s:CreateMaskTexture()
    m:SetTexture(UI.MEDIA .. "circle", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(s.port)
    s.port:AddMaskTexture(m)
  end
  s.cls = T.classIcon(s, 26)
  s.cls:SetPoint("CENTER", s.ring, "CENTER", 0, 0)
  s.name = T.text(s, 14, "ink")
  s.name:SetPoint("TOPLEFT", s.ring, "TOPRIGHT", 8, -8)
  s.name:SetWidth(UI.SIDE_W - 78)
  s.lvl = T.text(s, 11.5, "dim")
  s.lvl:SetPoint("TOPLEFT", s.name, "BOTTOMLEFT", 0, -3)
  s.xp = T.bar(s, 6, "xp")
  s.xp:SetPoint("TOPLEFT", s, "TOPLEFT", X, -66)
  s.xp:SetPoint("RIGHT", s, "RIGHT", -X, 0)
  T.tip(s.xp, function() return s.xpTip and L("Experience"), s.xpTip end)
  local y = -84
  local function head(text)
    local h = T.text(s, 13, "gold")
    h:SetPoint("TOPLEFT", X, y)
    y = y - 19
    return h
  end
  local function kv(label, tipT, tipD)
    local row = CreateFrame("Frame", nil, s)
    row:SetHeight(17)
    row:SetPoint("TOPLEFT", X, y) row:SetPoint("RIGHT", s, "RIGHT", -X, 0)
    row.k = T.text(row, 12, "dim") row.k:SetPoint("LEFT")
    row.v = T.text(row, 12, "ink", "RIGHT") row.v:SetPoint("RIGHT")
    row.label = label
    if tipT then T.tip(row, function() return L(tipT), L(tipD) end) end
    y = y - 17
    return row
  end
  s.hAll = head()
  s.kills = kv("Kills") s.deaths = kv("Deaths") s.assists = kv("Assists")
  s.points = kv("Points", "Points", POINTS_TIP)
  s.streak = kv("Streak right now", "Streak right now", "Kills in a row without dying, until now.")
  y = y - 8
  s.hGoal = head()
  s.goal = T.text(s, 12, "ink") s.goal:SetPoint("TOPLEFT", X, y) y = y - 16
  s.goalBar = T.bar(s, 6, "gold") s.goalBar:SetPoint("TOPLEFT", X, y) s.goalBar:SetPoint("RIGHT", s, "RIGHT", -X, 0) y = y - 16
  s.hRivals = head()
  s.r1l = T.text(s, 11.5, "dim") s.r1l:SetPoint("TOPLEFT", X, y) y = y - 15
  s.r1 = T.text(s, 12, "ink") s.r1:SetPoint("TOPLEFT", X, y) s.r1:SetWidth(UI.SIDE_W - 2 * X) y = y - 19
  s.r2l = T.text(s, 11.5, "dim") s.r2l:SetPoint("TOPLEFT", X, y) y = y - 15
  s.r2 = T.text(s, 12, "ink") s.r2:SetPoint("TOPLEFT", X, y) s.r2:SetWidth(UI.SIDE_W - 2 * X) y = y - 22
  s.hZone = head()
  s.zone = T.text(s, 12, "ink") s.zone:SetPoint("TOPLEFT", X, y) s.zone:SetWidth(UI.SIDE_W - 2 * X) y = y - 22
  s.back = T.button(s, "", UI.SIDE_W - 2 * X, 24, "btn")
  s.back:SetPoint("TOPLEFT", X, y - 4)
  s.back.onClick = function() UI.showProfile(nil) end
end

function UI.refreshSide()
  local s = ui.side
  local me = Core.me()
  local who = UI.profileName()
  local mine = who == me
  local c = DSDDB.chars[who] or {}
  -- the portrait: yours from the game (not in demo mode), else the class icon
  local real = mine and not (DSD.Demo and DSD.Demo.swapped) and SetPortraitTexture
  if real then
    pcall(SetPortraitTexture, s.port, "player")
    s.port:Show() s.cls:Hide()
  else
    s.port:Hide() s.cls:Show() s.cls:Set(c.class)
  end
  s.name:SetText(who)
  s.lvl:SetText(c.level and L("Level %d %s", c.level, T.className(c.class)) or T.className(c.class))
  local frac = (c.xp and c.xpMax and c.xpMax > 0) and c.xp / c.xpMax or nil
  s.xp:SetShown(frac ~= nil)
  s.xp:Set(frac or 0)
  s.xpTip = frac and c.level and L("%d%% to level %d", math.floor(frac * 100), c.level + 1) or nil
  local sum = Stats.summary(who, "all")
  s.hAll:SetText(L("All time"))
  for _, row in ipairs({ s.kills, s.deaths, s.assists, s.points, s.streak }) do row.k:SetText(L(row.label)) end
  s.kills.v:SetText(sum.k) s.deaths.v:SetText(sum.d) s.assists.v:SetText(sum.a)
  s.points.v:SetText(T.color(Stats.ptsText(sum.pts), "gold"))
  local st = mine and Core.myStreak() or (Core.currentStreaks()[who] or 0)
  s.streak.v:SetText(st >= 3 and T.color(st, "gold") or st)
  s.hGoal:SetText(L("Next goal"))
  local k, goal = Stats.nextGoal(who)
  s.goal:SetText(L("%d of %d kills", k, goal))
  s.goalBar:Set(k / goal)
  s.hRivals:SetText(L("Rivals"))
  local by, of = Stats.rivals(who)
  s.r1l:SetText(mine and L("Killed you most") or L("Killed them most"))
  s.r2l:SetText(mine and L("You killed most") or L("They killed most"))
  s.r1:SetText(by and (T.classText(by.name, by.c) .. " " .. by.n .. "x") or T.color(L("Nobody yet"), "dim"))
  s.r2:SetText(of and (T.classText(of.name, of.c) .. " " .. of.n .. "x") or T.color(L("Nobody yet"), "dim"))
  s.hZone:SetText(L("Best zone"))
  local bz = Stats.bestZone(who)
  s.zone:SetText(bz and Stats.zoneName(bz) or T.color(L("No fights yet"), "dim"))
  s.back:SetLabel(L("Back to my profile"))
  s.back:SetShown(not mine)
end

----------------------------------------------------------------------------------------------------
-- Page parts
----------------------------------------------------------------------------------------------------

local PERIODS = { "today", "week", "month", "all" }
local function periodLabels() return { L("Today"), L("Week"), L("Month"), L("All time") } end

-- four tiles: kills, deaths, assists, streak
local function tiles(page, anchorY)
  local row = CreateFrame("Frame", nil, page)
  row:SetHeight(58)
  row:SetPoint("TOPLEFT", page, "TOPLEFT", 14, anchorY)
  row:SetPoint("TOPRIGHT", page, "TOPRIGHT", -14, anchorY)
  row.cards = {}
  local tips = { { "Kills", "Enemy players you landed the killing blow on." },
    { "Deaths", "Times an enemy player killed you. Falling does not count." },
    { "Assists", "You helped, someone else got the killing blow." }, { "Kill streak", "Kills in a row without dying." } }
  for i = 1, 4 do
    local c = T.card(row)
    c.label = T.text(c, 12, "dim") c.label:SetPoint("TOPLEFT", 10, -8)
    c.value = T.text(c, 26, i == 4 and "gold" or "ink") c.value:SetPoint("TOPLEFT", c.label, "BOTTOMLEFT", 0, -3)
    T.tip(c, function() return L(tips[i][1]), L(tips[i][2]) end)
    row.cards[i] = c
  end
  row:SetScript("OnSizeChanged", function(self, w)
    w = w or self:GetWidth()
    local cw = (w - 3 * 8) / 4
    for i, c in ipairs(self.cards) do
      c:ClearAllPoints()
      c:SetPoint("TOPLEFT", self, "TOPLEFT", (i - 1) * (cw + 8), 0)
      c:SetSize(cw, 58)
    end
  end)
  function row:Set(k, d, a, st, best)
    local labels = { L("Kills"), L("Deaths"), L("Assists"), best and L("Best streak") or L("Streak right now") }
    local vals = { k, d, a, st }
    for i, c in ipairs(self.cards) do c.label:SetText(labels[i]) c.value:SetText(vals[i]) end
  end
  return row
end

-- a line of a fight: its mark, "You killed <name>", how long ago
local function fightRow(parent, w)
  local r = CreateFrame("Button", nil, parent)
  r:SetHeight(25)
  r.mark = T.mark(r, 11)
  r.mark:SetPoint("LEFT", 8, 0)
  r.text = T.text(r, 12.5, "ink")
  r.text:SetPoint("LEFT", r.mark, "RIGHT", 9, 0)
  r.when = T.text(r, 12, "dim", "RIGHT")
  r.when:SetPoint("RIGHT", -8, 0)
  r.text:SetPoint("RIGHT", r.when, "LEFT", -6, 0)
  r.bg = r:CreateTexture(nil, "BACKGROUND")
  r.bg:SetAllPoints()
  r.bg:SetColorTexture(0, 0, 0, 0)
  r.line = r:CreateTexture(nil, "BORDER")
  r.line:SetHeight(1) r.line:SetPoint("BOTTOMLEFT") r.line:SetPoint("BOTTOMRIGHT")
  r.line:SetColorTexture(1, 1, 1, 0.045)
  r.hl = T.hover(r)
  r.hl:SetAllPoints()
  -- a short gold glow on a fight opened from the map
  r.flash = r:CreateTexture(nil, "BACKGROUND", nil, 2)
  r.flash:SetAllPoints()
  r.flash:Hide()
  function r:Flash()
    local c = T.C("gold")
    self.flash:SetColorTexture(c[1], c[2], c[3], 0.35)
    self.flash:Show()
    self.flashLeft = 1.6
    self:SetScript("OnUpdate", function(me, el)
      me.flashLeft = me.flashLeft - (el or 0)
      if me.flashLeft <= 0 then me.flash:Hide() me:SetScript("OnUpdate", nil) return end
      me.flash:SetAlpha(math.min(1, me.flashLeft / 0.8))
    end)
  end

  function r:SetFight(rec, selected)
    self.rec = rec
    local kind = rec.kind == "K" and "kill" or rec.kind == "A" and "assist" or "death"
    self.mark:Kind(kind)
    local name = T.classText(rec.foe or "?", rec.fc)
    local text
    if rec.who == Core.me() then
      text = rec.kind == "K" and L("You killed %s", name) or rec.kind == "A" and L("You helped kill %s", name)
        or L("You died to %s", name)
    else
      local who = T.classText(rec.who, classOf(rec.who))
      text = rec.kind == "K" and L("%s killed %s", who, name) or rec.kind == "A" and L("%s helped kill %s", who, name)
        or L("%s died to %s", who, name)
    end
    self.text:SetText(text)
    self.when:SetText(UI.ago(rec.t))
    if selected then T.solid(self.bg, "sel") else self.bg:SetColorTexture(0, 0, 0, 0) end
  end
  return r
end
UI.fightRow = fightRow

-- everyone's fights: you, your other characters and your friends (newest first)
function UI.allFights(filter)
  local people = {}
  for _, p in ipairs(Stats.people()) do people[p] = true end
  return Core.records(function(r)
    return (r.kind == "K" or r.kind == "D" or r.kind == "A") and people[r.who] and (not filter or filter(r))
  end)
end

-- your own fights: this character and your others (newest first)
function UI.myFights(filter)
  return Core.records(function(r)
    return (r.kind == "K" or r.kind == "D" or r.kind == "A") and Core.isOwn(r.who) and (not filter or filter(r))
  end)
end

----------------------------------------------------------------------------------------------------
-- Home
----------------------------------------------------------------------------------------------------

function UI.buildHome(page)
  page.period = 1
  page.title, page.desc = T.heading(page)
  page.title:SetPoint("TOPLEFT", 14, -12)
  page.seg = T.seg(page, periodLabels(), function(i) page.period = i page:Refresh() end)
  page.seg:SetPoint("TOPRIGHT", -14, -14)
  page.tiles = tiles(page, -54)

  -- friends
  page.fh = T.text(page, 13.5, "gold")
  page.fh:SetPoint("TOPLEFT", 14, -126)
  page.fhint = T.text(page, 12, "dim")
  page.fhint:SetPoint("LEFT", page.fh, "RIGHT", 6, 0)
  page.add = T.button(page, "", nil, 24, "btn")
  page.add:SetPoint("TOPRIGHT", -14, -120)
  page.add.onClick = function() UI.selectTab("friends") end
  page.scroll = T.scroll(page)
  page.scroll:SetPoint("TOPLEFT", 14, -150)
  page.scroll:SetPoint("RIGHT", page, "RIGHT", -14, 0)
  page.scroll:SetHeight(22 + 5 * 25)
  page.table = T.table(page.scroll.child, {
    { key = "who", title = function() return L("Name") end, kind = "who", width = 200, sort = true, desc = false },
    { key = "lvl", title = function() return L("Level") end, kind = "xp", width = 64, justify = "CENTER", sort = true },
    { key = "k", title = function() return L("Kills") end, width = 62, justify = "CENTER", sort = true },
    { key = "d", title = function() return L("Deaths") end, width = 62, justify = "CENTER", sort = true },
    { key = "a", title = function() return L("Assists") end, width = 62, justify = "CENTER", sort = true },
    { key = "kd", title = function() return L("K/D") end, width = 62, justify = "CENTER", sort = true,
      tip = { L("K/D"), L("Kills divided by deaths. Above 1 means you win more than you lose.") } },
    { key = "st", title = function() return L("Streak") end, width = 62, justify = "CENTER", sort = true,
      tip = { L("Streak right now"), L("Kills in a row without dying, until now.") } },
    { key = "status", title = function() return L("Status") end, width = 110 },
  }, 25)
  page.table:SetPoint("TOPLEFT") page.table:SetPoint("TOPRIGHT")

  -- latest fights and highlights
  page.lh = T.text(page, 13.5, "gold")
  page.hh = T.text(page, 13.5, "gold")
  page.lrows, page.hrows = {}, {}
  function page:EnsureRows(count)
  for i = #self.lrows + 1, count do
    local r = fightRow(page)
    r:SetScript("OnClick", function(self) UI.openFight(self.rec) end)
    page.lrows[i] = r
    local h = CreateFrame("Frame", nil, page)
    h:SetHeight(25)
    h.k = T.text(h, 12, "dim") h.k:SetPoint("LEFT", 8, 0) h.k:SetWidth(100)
    h.n = T.text(h, 12.5, "ink") h.n:SetPoint("LEFT", h.k, "RIGHT", 4, 0)
    h.v = T.text(h, 12.5, "ink", "RIGHT") h.v:SetPoint("RIGHT", -8, 0)
    h.line = h:CreateTexture(nil, "BORDER")
    h.line:SetHeight(1) h.line:SetPoint("BOTTOMLEFT") h.line:SetPoint("BOTTOMRIGHT")
    h.line:SetColorTexture(1, 1, 1, 0.045)
    page.hrows[i] = h
  end
  end
  page:EnsureRows(3)
  page.none = T.text(page, 12, "dim")
  page.hnone = T.text(page, 12, "dim")

  -- the first day: steps instead of numbers
  page.steps = T.card(page)
  page.steps:SetPoint("TOPLEFT", 14, -122)
  page.steps:SetPoint("RIGHT", page, "RIGHT", -14, 0)
  page.steps:SetHeight(3 * 58 + 8)
  page.stepRows = {}
  local stepDefs = {
    { "Win a fight in the open world", "DSD counts every enemy player you kill. You do not need to press anything." },
    { "Add your friends", "They need DSD too, and they need to add you." },
    { "Hear the announcer", "Play a call now and check the volume." },
  }
  for i, d in ipairs(stepDefs) do
    local ctl
    if i == 1 then ctl = T.text(page.steps, 12, "dim", "RIGHT") ctl:SetWidth(90)
    elseif i == 2 then ctl = T.button(page.steps, "", nil, 24, "go") ctl.onClick = function() UI.selectTab("friends") end
    else ctl = T.button(page.steps, "", nil, 24, "btn") ctl.onClick = function() DSD.Announce.testCall("mega_kill") end end
    local r = T.settingRow(page.steps, 600, "", "", ctl, 58)
    r:SetPoint("TOPLEFT", 0, -4 - (i - 1) * 58)
    r:SetPoint("RIGHT", page.steps, "RIGHT", 0, 0)
    r.def, r.ctl = d, ctl
    page.stepRows[i] = r
  end
  page.foot = T.text(page, 12, "dim")
  page.foot:SetPoint("BOTTOMLEFT", 14, 14)

  -- how many rows fit: 5 friends and 3 fights normally, more in the big window
  function page:RowCounts()
    if not Core.S().maximized then return 5, 3 end
    local extra = math.max(0, UI.H - UI.NORMAL_H)
    local fr = 5 + math.floor(extra * 0.4 / 25)
    local lr = math.floor((UI.H - UI.TOP_H - 1 - 12 - 330 - (fr - 5) * 25) / 25)
    return fr, math.max(3, lr)
  end

  function page:Layout()
    local w = UI.pageWidth()
    local colW = (w - 28 - 18) / 2
    local fr, lr = self:RowCounts()
    self.nFriends, self.nRows = fr, lr
    self:EnsureRows(lr)
    local y0 = 310 + (fr - 5) * 25
    self.lh:ClearAllPoints()
    self.lh:SetPoint("TOPLEFT", self, "TOPLEFT", 14, -y0)
    self.hh:ClearAllPoints()
    self.hh:SetPoint("TOPLEFT", self, "TOPLEFT", 14 + colW + 18, -y0)
    for i = 1, #self.lrows do
      local r, h = self.lrows[i], self.hrows[i]
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", self, "TOPLEFT", 14, -(y0 + 20) - (i - 1) * 25)
      r:SetWidth(colW)
      h:ClearAllPoints()
      h:SetPoint("TOPLEFT", self, "TOPLEFT", 14 + colW + 18, -(y0 + 20) - (i - 1) * 25)
      h:SetWidth(colW)
    end
    self.none:ClearAllPoints() self.none:SetPoint("TOPLEFT", self.lrows[1], "TOPLEFT", 8, -6)
    self.hnone:ClearAllPoints() self.hnone:SetPoint("TOPLEFT", self.hrows[1], "TOPLEFT", 8, -6)
    -- the name column takes what is left
    local fixed = 64 + 62 * 5 + 110
    self.table.cols[1].width = math.max(150, w - 28 - fixed - 6)
  end

  function page:Refresh()
    self:Layout()
    local me = Core.me()
    local period = PERIODS[self.period]
    self.seg:SetLabels(periodLabels())
    self.seg:Set(self.period)
    self.seg:ClearAllPoints() self.seg:SetPoint("TOPRIGHT", self, "TOPRIGHT", -14, -14)
    local empty = #UI.myFights() == 0
    -- tiles
    local sum = Stats.summary(me, period)
    if self.period == 1 then self.tiles:Set(sum.k, sum.d, sum.a, Core.myStreak())
    else self.tiles:Set(sum.k, sum.d, sum.a, sum.best, true) end
    for _, x in ipairs({ self.fh, self.fhint, self.add, self.scroll, self.lh, self.hh, self.none, self.hnone }) do x:SetShown(not empty) end
    for i = 1, #self.lrows do self.lrows[i]:SetShown(false) self.hrows[i]:SetShown(false) end
    self.steps:SetShown(empty)
    self.seg:SetShown(not empty)
    self.foot:SetShown(empty)
    if empty then
      self.title:SetText(L("Ready for your first fight"))
      self.desc:SetText(L("DSD is running. Your numbers show up here by themselves."))
      for i, r in ipairs(self.stepRows) do
        r.title:SetText(L(r.def[1])) r.desc:SetText(L(r.def[2]))
      end
      self.stepRows[1].ctl:SetText(L("Waiting"))
      self.stepRows[2].ctl:SetLabel(L("Add friend"))
      self.stepRows[3].ctl:SetLabel(L("Test"))
      self.foot:SetText(L("Everything else, like language, sound and popups, is in Settings."))
      self.tiles:Set(0, 0, 0, 0)
      return
    end
    self.title:SetText(L(({ "Today", "This week", "This month", "All time" })[self.period]))
    self.desc:SetText(L("Your open-world fights and how your friends are doing."))
    self.fh:SetText(L("Friends"))
    self.fhint:SetText(L("Click a name to see the profile"))
    self.add:SetLabel(L("Add friend"))
    -- the friends table (you first)
    local data = {}
    local prof = UI.profileName()
    local streaks = Core.currentStreaks()
    for _, who in ipairs(Stats.people()) do
      local s = Stats.summary(who, period)
      local st = who == me and Core.myStreak() or (streaks[who] or 0)
      local c = DSDDB.chars[who] or {}
      local status
      if who == me then status = { L("You"), "dim" }
      elseif Core.isOwn(who) then status = { L("Your character"), "dim" }
      else
        local f = Core.friend(who)
        if f and f.online then status = { L("Online"), "up" }
        elseif f and f.lastSeen then status = { UI.ago(f.lastSeen), "dim" }
        else status = { L("Not seen yet"), "dim" } end
      end
      local kd = s.k / math.max(1, s.d)
      data[#data + 1] = {
        cells = { who = { who, c.class }, lvl = { c.level or "-", (c.xp and c.xpMax and c.xpMax > 0) and c.xp / c.xpMax or nil },
          k = s.k, d = s.d, a = s.a, kd = (s.k + s.d > 0) and { string.format("%.2f", kd), T.kdKey(kd) } or { "-", "dim" },
          st = { st, st >= 3 and "gold" or "ink" }, status = status },
        sort = { who = who, lvl = c.level or 0, kd = (s.k + s.d > 0) and kd or -1, st = st },
        selected = UI.sideShown() and who == prof,
        onClick = function() UI.showProfile(who) end,
      }
    end
    local n = self.table:SetData(data)
    self.scroll.child:SetHeight(self.table:GetHeight())
    self.scroll:SetHeight(math.min(22 + self.nFriends * 25, 22 + n * 25))
    self.scroll:Update()
    -- latest fights
    self.lh:SetText(L("Your latest fights"))
    local recs = UI.myFights()
    for i = 1, self.nRows do
      if recs[i] then self.lrows[i]:SetFight(recs[i]) self.lrows[i]:Show() end
    end
    -- highlights
    self.hh:SetText(L("Highlights"))
    local hl = Stats.highlights(period)
    for i = 1, self.nRows do
      local h, x = self.hrows[i], hl[i]
      if x then
        h.k:SetText(L(x[1]))
        h.n:SetText(T.classText(x[2], classOf(x[2])))
        h.v:SetText(x.at and L("at %s", x[3]) or x[3])
        h:Show()
      end
    end
    self.none:SetText(#recs == 0 and L("No fights yet") or "")
    self.hnone:SetText(#hl == 0 and L("Nothing yet in this time.") or "")
  end
end

----------------------------------------------------------------------------------------------------
-- Fights
----------------------------------------------------------------------------------------------------

local KINDS = { false, "K", "D", "A" }

function UI.buildFights(page)
  page.filter, page.query, page.sel = 1, "", nil
  page.title, page.desc = T.heading(page)
  page.title:SetPoint("TOPLEFT", 14, -12)
  page.search = T.input(page, 190, "")
  page.search:SetPoint("TOPRIGHT", -14, -14)
  page.search.onChange = function(text) page.query = text page:Refresh() end
  page.seg = T.seg(page, { "All", "Kills", "Deaths", "Assists" }, function(i) page.filter = i page:Refresh() end)
  page.seg:SetPoint("RIGHT", page.search, "LEFT", -8, 0)
  page.who = "all"
  page.whoDD = T.dropdown(page, 140, {}, function(_, key) page.who = key page.sel = nil page:Refresh() end)
  T.tip(page.whoDD, function() return L("Whose fights"), L("Everyone, only yours, or one friend.") end)

  page.list = T.scroll(page)
  page.list:SetPoint("TOPLEFT", 14, -54)
  page.list:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -320, 12)
  page.rows, page.heads = {}, {}

  -- the fight's card
  local c = T.card(page)
  page.card = c
  c:SetPoint("TOPRIGHT", page, "TOPRIGHT", -14, -54)
  c:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -14, 12)
  c:SetWidth(294)
  c.title = T.text(c, 17, "up") c.title:SetPoint("TOPLEFT", 12, -12)
  c.where = T.text(c, 12, "dim") c.where:SetPoint("TOPLEFT", c.title, "BOTTOMLEFT", 0, -3)
  c.where:SetWidth(270)
  c.hEnemy = T.text(c, 13.5, "gold") c.hEnemy:SetPoint("TOPLEFT", 12, -66)
  c.enemy = T.who(c, 18) c.enemy:SetPoint("TOPLEFT", 12, -86)
  c.elvl = T.text(c, 12, "dim") c.elvl:SetPoint("TOPLEFT", 12, -108)
  c.hFight = T.text(c, 13.5, "gold") c.hFight:SetPoint("TOPLEFT", 12, -138)
  c.fight = T.wrap(T.text(c, 12, "ink"), 270) c.fight:SetPoint("TOPLEFT", 12, -157)
  c.fight:SetJustifyV("TOP")
  c.hSpecial = T.text(c, 13.5, "gold") c.hSpecial:SetPoint("TOPLEFT", c.fight, "BOTTOMLEFT", 0, -14)
  c.special = T.wrap(T.text(c, 12, "ink"), 270) c.special:SetPoint("TOPLEFT", c.hSpecial, "BOTTOMLEFT", 0, -5)
  c.special:SetJustifyV("TOP")
  c.map = T.button(c, "", nil, 24, "btn")
  c.map:SetPoint("BOTTOMLEFT", 12, 12)
  c.map.onClick = function()
    local r = page.sel
    local id = r and Stats.zoneOf(r)
    if id then UI.pages.map:OpenZone(id, 4) UI.selectTab("map") end
  end
  c.remove = T.button(c, "", nil, 24, "quiet")
  c.remove:SetPoint("BOTTOMRIGHT", -12, 14)
  c.remove.onClick = function()
    local r = page.sel
    if r then
      local ok, why = Core.removeManual(r.id)
      if not ok then UI.say(why) else page.sel = nil end
      UI.refresh()
    end
  end
  c.empty = T.text(c, 12, "dim") c.empty:SetPoint("TOPLEFT", 12, -14)
  page.empty = T.text(page, 12, "dim")
  page.empty:SetPoint("TOPLEFT", page.list, "TOPLEFT", 8, -8)

  function page:Card(r)
    local parts = { c.title, c.where, c.hEnemy, c.enemy, c.elvl, c.hFight, c.fight, c.hSpecial, c.special, c.map, c.remove }
    for _, x in ipairs(parts) do x:SetShown(r ~= nil) end
    c.empty:SetShown(r == nil)
    c.empty:SetText(L("Click a fight to see more."))
    if not r then return end
    local kind = r.kind == "K" and "Kill" or r.kind == "A" and "Assist" or "Death"
    c.title:SetText(L(kind) .. (r.man and T.color("  " .. L("(added by hand)"), "dim") or ""))
    T.setColor(c.title, r.kind == "K" and "kill" or r.kind == "A" and "assist" or "death")
    c.where:SetText((r.who ~= Core.me() and (r.who .. ", ") or "") .. Stats.recordZone(r) .. ", " .. UI.ago(r.t))
    c.hEnemy:SetText(L("Enemy"))
    c.enemy:Set(r.foe or "?", r.fc)
    c.elvl:SetText(r.fl and L("Level %s %s", r.fl > 0 and r.fl or "??", T.className(r.fc)) or T.className(r.fc))
    c.hFight:SetText(L("Players in the fight"))
    local nA, nE = 1 + #(r.allies or {}), math.max(1, #(r.enemies or {}))
    local fight = string.format("%d vs %d", nA, nE)
    if #(r.allies or {}) > 0 then fight = fight .. "\n" .. L("With %s", table.concat(r.allies, ", ")) end
    if r.kind == "A" and r.by then fight = fight .. "\n" .. L("Killed by %s", r.by) end
    c.fight:SetText(fight)
    -- what was special about it
    local info = Stats.info(r)
    local sp = {}
    if r.kind == "K" then
      local fb = Core.firstBlood(Core.dayKey(r.t))
      if fb and fb.id == r.id then sp[#sp + 1] = L("First blood of the day") end
      if (r.st or 0) >= 3 then sp[#sp + 1] = DSD.Announce.streakText(r) end
      if (r.mk or 1) >= 2 then sp[#sp + 1] = L("%d kills in a row", r.mk) end
      if info.goliath then sp[#sp + 1] = L("David vs Goliath") end
      if info.revenge then sp[#sp + 1] = L("Revenge on your nemesis") end
      if info.liberated then sp[#sp + 1] = L("Won back %s", Stats.zoneName(info.liberated)) end
      if info.grey then sp[#sp + 1] = L("Grey kill (far below your level)") end
      local how = {}
      if info.color then how[#how + 1] = L(info.color) .. " " .. Stats.ptsText(info.base) end
      if (info.mult or 1) > 1 then how[#how + 1] = L("%d kills in a row: x%s", info.chain, Stats.ptsText(info.mult)) end
      if info.revenge then how[#how + 1] = L("nemesis +%d", Stats.NEMESIS_BONUS) end
      if info.grey and (info.pts or 0) < (info.base or 0) * (info.mult or 1) then how[#how + 1] = L("grey limit for today") end
      sp[#sp + 1] = L("Points: %s", Stats.ptsText(info.pts)) .. (#how > 0 and ("  (" .. table.concat(how, ", ") .. ")") or "")
    elseif r.kind == "D" then
      if (info.nemesis or 0) >= Stats.NEMESIS_AT then sp[#sp + 1] = L("Nemesis: killed you %d times", info.nemesis) end
      if info.lowfail then sp[#sp + 1] = L("Low-level fail") end
    end
    if r.tm then sp[#sp + 1] = L("Team kill with %s", r.tm) end
    c.hSpecial:SetShown(#sp > 0)
    c.hSpecial:SetText(L("Special"))
    c.special:SetText(table.concat(sp, "\n"))
    c.map:SetLabel(L("Show on map"))
    c.map:SetEnabledLook(Stats.zoneOf(r) ~= nil)
    c.remove:SetLabel(L("Remove"))
    c.remove:SetShown(r.who == Core.me() and not (DSD.Demo and DSD.Demo.swapped))
    T.tip(c.remove, function() return L("Remove"), L("Takes this fight out of your numbers, for your friends too.") end)
  end

  function page:Refresh()
    self.title:SetText(L("Fights"))
    self.desc:SetText(L("Every open-world fight. Click one to see more."))
    self.search:SetHint(L("Search a player or zone"))
    self.seg:SetLabels({ L("All"), L("Kills"), L("Deaths"), L("Assists") })
    self.seg:Set(self.filter)
    self.seg:ClearAllPoints() self.seg:SetPoint("RIGHT", self.search, "LEFT", -8, 0)
    local want = KINDS[self.filter]
    local q = (self.query or ""):lower()
    local opts = { { "all", L("Everyone") }, { "me", L("Only mine") } }
    for _, p in ipairs(Stats.people()) do if not Core.isOwn(p) then opts[#opts + 1] = { p, p } end end
    local known = false
    for _, o in ipairs(opts) do if o[1] == self.who then known = true end end
    if not known then self.who = "all" end
    self.whoDD:SetOptions(opts)
    self.whoDD:SetKey(self.who)
    self.whoDD:ClearAllPoints() self.whoDD:SetPoint("RIGHT", self.seg, "LEFT", -8, 0)
    local who = self.who
    local recs = UI.allFights(function(r)
      if want and r.kind ~= want then return false end
      if who == "me" and not Core.isOwn(r.who) then return false end
      if who ~= "all" and who ~= "me" and r.who ~= who then return false end
      if q ~= "" then
        local hay = ((r.foe or "") .. " " .. (r.who or "") .. " " .. (r.z or "") .. " " .. Stats.recordZone(r)):lower()
        if not hay:find(q, 1, true) then return false end
      end
      return true
    end)
    -- at most 400 rows, but never fewer than it takes to reach the selected fight (opened from the map, say)
    local keep = 400
    local selId = self.focus or (self.sel and self.sel.id)
    if selId then
      for i, r in ipairs(recs) do if r.id == selId then keep = math.max(keep, i) break end end
    end
    while #recs > keep do table.remove(recs) end
    local focusY
    local child = self.list.child
    local y, n, h, lastDay = 0, 0, 0, nil
    for _, r in ipairs(recs) do
      local day = UI.dayTitle(r.t or 0)
      if day ~= lastDay then
        h = h + 1
        local hd = self.heads[h] or T.text(child, 12, "dim")
        self.heads[h] = hd
        hd:ClearAllPoints()
        hd:SetPoint("TOPLEFT", child, "TOPLEFT", 8, -(y + 8))
        hd:SetText(day)
        hd:Show()
        y = y + 26
        lastDay = day
      end
      n = n + 1
      local row = self.rows[n]
      if not row then
        row = fightRow(child)
        row:SetScript("OnClick", function(rw) page.sel = rw.rec page:Refresh() end)
        self.rows[n] = row
      end
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
      row:SetPoint("RIGHT", child, "RIGHT", -6, 0)
      row:SetFight(r, self.sel and self.sel.id == r.id)
      row:Show()
      if self.focus and r.id == self.focus then focusY = y row:Flash() end
      y = y + 25
    end
    for i = n + 1, #self.rows do self.rows[i]:Hide() end
    for i = h + 1, #self.heads do self.heads[i]:Hide() end
    child:SetHeight(math.max(1, y))
    self.list:Update()
    if focusY then
      -- the opened fight in the middle of the list
      local h = self.list:GetHeight() or 300
      local max = math.max(0, y - h)
      self.list:SetVerticalScroll(math.max(0, math.min(max, focusY - h / 2 + 12)))
      self.list:Update()
    end
    self.focus = nil
    self.empty:SetShown(n == 0)
    self.empty:SetText((q ~= "" or want) and L("Nothing found. Try another name or filter.") or L("No fights yet"))
    if self.sel and not DSDDB.records[self.sel.id] then self.sel = nil end
    if not self.sel and recs[1] then self.sel = recs[1] if self.rows[1] then self.rows[1]:SetFight(recs[1], true) end end
    self:Card(self.sel and Core.live(self.sel) and self.sel or nil)
  end
end

-- open a fight on the Fights tab: every filter off, the list scrolled to it, the fight selected and lit up
function UI.openFight(r)
  if not r then return end
  local p = UI.pages.fights
  p.filter, p.who, p.query = 1, "all", ""
  p.sel, p.focus = r, r.id
  if p.search:GetText() ~= "" then p.search:SetText("") end
  UI.selectTab("fights")
  if p.focus then p:Refresh() end     -- not done by selectTab (the window is closed)
end

----------------------------------------------------------------------------------------------------
-- Leaderboard: This week | All time | Classes (the trophies have their own tab since 4.1.0)
----------------------------------------------------------------------------------------------------

function UI.buildBoard(page)
  page.view = 1
  page.title, page.desc = T.heading(page)
  page.title:SetPoint("TOPLEFT", 14, -12)
  page.seg = T.seg(page, { "This week", "All time", "Classes" }, function(i) page.view = i page:Refresh() end)
  page.seg:SetPoint("TOPRIGHT", -14, -14)

  -- This week
  local wk = CreateFrame("Frame", nil, page)
  page.week = wk
  wk:SetPoint("TOPLEFT", 14, -54) wk:SetPoint("BOTTOMRIGHT", -14, 12)
  wk.card = T.card(wk)
  wk.card:SetPoint("TOPLEFT") wk.card:SetPoint("TOPRIGHT")
  wk.rows = {}
  for i = 1, 8 do
    local r = CreateFrame("Button", nil, wk.card)
    r:SetHeight(26)
    r:SetPoint("TOPLEFT", 10, -6 - (i - 1) * 26) r:SetPoint("RIGHT", wk.card, "RIGHT", -10, 0)
    r.rank = T.text(r, 15, "dim") r.rank:SetPoint("LEFT", 0, 0) r.rank:SetWidth(18)
    r.who = T.who(r, 18) r.who:SetPoint("LEFT", 26, 0)
    r.bar = T.bar(r, 12, "barOff")
    r.bar:SetPoint("LEFT", r, "LEFT", 190, 0) r.bar:SetPoint("RIGHT", r, "RIGHT", -40, 0)
    r.pts = T.text(r, 12.5, "ink", "RIGHT") r.pts:SetPoint("RIGHT", 0, 0)
    r:SetScript("OnClick", function(self) if self.name then UI.selectTab("home") UI.showProfile(self.name) end end)
    wk.rows[i] = r
  end
  wk.bh = T.text(wk, 13.5, "gold")
  wk.all = T.button(wk, "", nil, 20, "quiet")
  wk.all.onClick = function() UI.selectTab("trophies") end
  wk.tiles = {}
  for i = 1, 4 do
    local c = T.card(wk)
    c:SetHeight(62)
    c.k = T.text(c, 12, "dim") c.k:SetPoint("TOPLEFT", 10, -8)
    c.n = T.text(c, 12.5, "ink") c.n:SetPoint("TOPLEFT", c.k, "BOTTOMLEFT", 0, -4)
    c.v = T.text(c, 12.5, "ink") c.v:SetPoint("TOPLEFT", c.n, "BOTTOMLEFT", 0, -3)
    wk.tiles[i] = c
  end
  wk.ch = T.card(wk) wk.bo = T.card(wk)
  for _, c in ipairs({ wk.ch, wk.bo }) do
    c:SetHeight(76)
    c.h = T.text(c, 13.5, "gold") c.h:SetPoint("TOPLEFT", 10, -8)
    c.t = T.text(c, 12.5, "ink") c.t:SetPoint("TOPLEFT", c.h, "BOTTOMLEFT", 0, -5) c.t:SetPoint("RIGHT", -10, 0)
    c.bar = T.bar(c, 5, "gold") c.bar:SetPoint("TOPLEFT", c.t, "BOTTOMLEFT", 0, -6) c.bar:SetPoint("RIGHT", -10, 0)
    c.d = T.text(c, 12, "dim") c.d:SetPoint("BOTTOMLEFT", 10, 8)
  end

  -- All time: everyone by total points, with K / D / A and best streak
  page.allTime = T.table(page, {
    { key = "rank", title = "#", width = 34, justify = "CENTER" },
    { key = "who", title = function() return L("Name") end, kind = "who", width = 220, sort = true, desc = false },
    { key = "pts", title = function() return L("Points") end, width = 80, justify = "CENTER", sort = true,
      tip = { L("Points"), L(POINTS_TIP) } },
    { key = "k", title = function() return L("Kills") end, width = 66, justify = "CENTER", sort = true },
    { key = "d", title = function() return L("Deaths") end, width = 66, justify = "CENTER", sort = true },
    { key = "a", title = function() return L("Assists") end, width = 66, justify = "CENTER", sort = true },
    { key = "kd", title = function() return L("K/D") end, width = 66, justify = "CENTER", sort = true },
    { key = "best", title = function() return L("Best streak") end, width = 96, justify = "CENTER", sort = true },
  }, 30)
  page.allTime:SetPoint("TOPLEFT", 14, -54) page.allTime:SetPoint("RIGHT", -14, 0)
  page.allTime.sortKey, page.allTime.sortDesc = "pts", true

  -- Classes
  page.classes = T.table(page, {
    { key = "cls", title = function() return L("Class") end, kind = "who", width = 190 },
    { key = "k", title = function() return L("You killed them") end, kind = "bar", width = 260 },
    { key = "d", title = function() return L("They killed you") end, kind = "bar", width = 260 },
    { key = "kd", title = function() return L("K/D") end, width = 60, justify = "CENTER" },
  }, 34)
  page.classes:SetPoint("TOPLEFT", 14, -54) page.classes:SetPoint("RIGHT", -14, 0)
  page.cnone = T.text(page, 12, "dim")
  page.cnone:SetPoint("TOPLEFT", 22, -84)

  function page:Refresh()
    local w = UI.pageWidth() - 28
    self.seg:SetLabels({ L("This week"), L("All time"), L("Classes") })
    self.seg:Set(self.view)
    self.seg:ClearAllPoints() self.seg:SetPoint("TOPRIGHT", self, "TOPRIGHT", -14, -14)
    self.title:SetText(L("Leaderboard"))
    self.week:SetShown(self.view == 1)
    self.allTime:SetShown(self.view == 2)
    self.classes:SetShown(self.view == 3)
    self.cnone:SetShown(false)
    local S = Core.S()
    if self.view == 1 then
      self.desc:SetText(L("Points this week. A new round starts every Monday."))
      local board = Stats.weekBoard()
      local top = math.max(1, board[1] and board[1].pts or 1)
      local n = math.min(#board, #wk.rows)
      for i, r in ipairs(wk.rows) do
        local b = board[i]
        if b then
          r.name = b.who
          r.rank:SetText(i) T.setColor(r.rank, i == 1 and "gold" or "dim")
          r.who:Set(b.who, classOf(b.who))
          r.bar:Set(b.pts / top, i == 1 and "gold" or "barOff")
          r.pts:SetText(Stats.ptsText(b.pts))
          r:Show()
        else r:Hide() r.name = nil end
      end
      wk.card:SetHeight(12 + n * 26)
      local y = -(12 + n * 26) - 12
      wk.bh:ClearAllPoints() wk.bh:SetPoint("TOPLEFT", wk, "TOPLEFT", 0, y)
      wk.bh:SetText(L("Best of the week"))
      wk.all:ClearAllPoints() wk.all:SetPoint("TOPRIGHT", wk, "TOPRIGHT", 0, y + 2)
      wk.all:SetLabel(L("All trophies"), true)
      T.setColor(wk.all.label, "gold")
      local best = Stats.weekBest()
      local defs = { { "Longest streak", best.streak }, { "Best K/D", best.kd }, { "Most assists", best.assists }, { "Most deaths", best.deaths } }
      local tw = (w - 3 * 8) / 4
      for i, c in ipairs(wk.tiles) do
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", wk, "TOPLEFT", (i - 1) * (tw + 8), y - 20)
        c:SetWidth(tw)
        local d = defs[i]
        c.k:SetText(L(d[1]))
        if d[2] then c.n:SetText(T.classText(d[2].who, classOf(d[2].who))) c.v:SetText(d[2].text)
        else c.n:SetText(T.color(L("Nobody yet"), "dim")) c.v:SetText("") end
      end
      y = y - 20 - 62 - 10
      local cards = {}
      if S.weekly then cards[#cards + 1] = wk.ch end
      if S.bounty then cards[#cards + 1] = wk.bo end
      wk.ch:Hide() wk.bo:Hide()
      local cw = #cards > 0 and (w - (#cards - 1) * 8) / #cards or w
      for i, c in ipairs(cards) do
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", wk, "TOPLEFT", (i - 1) * (cw + 8), y)
        c:SetWidth(cw)
        c:Show()
      end
      if S.weekly then
        local q = Stats.weekly()
        wk.ch.h:SetText(L("Weekly challenge"))
        wk.ch.t:SetText(L(q.text))
        wk.ch.bar:Set(q.cur / q.goal) wk.ch.bar:Show()
        wk.ch.d:SetText(q.cur >= q.goal and T.color(L("Done"), "up") or L("%d of %d done", q.cur, q.goal))
      end
      if S.bounty then
        local b = Stats.bounty()
        wk.bo.h:SetText(L("Bounty"))
        wk.bo.bar:Hide()
        if b then
          wk.bo.t:SetText(L("Kill %s", T.classText(b.foe, b.c)))
          wk.bo.d:SetText(b.claimedBy and T.color(L("Claimed by %s", b.claimedBy), "up")
            or L("Killed your group %d times this week", b.n))
        else
          wk.bo.t:SetText(L("No bounty yet."))
          wk.bo.d:SetText(L("An enemy who kills your group 3 times this week gets one."))
        end
      end
    elseif self.view == 2 then
      self.desc:SetText(L("Everyone's points since they started. Click a name to see the profile."))
      local data = {}
      for i, b in ipairs(Stats.allTimeBoard()) do
        local s = b.s
        local kd = s.k / math.max(1, s.d)
        data[#data + 1] = {
          cells = { rank = { i, i == 1 and "gold" or "dim" }, who = { b.who, classOf(b.who) }, pts = { Stats.ptsText(b.pts), "gold" },
            k = s.k, d = s.d, a = s.a, kd = (s.k + s.d > 0) and { string.format("%.2f", kd), T.kdKey(kd) } or { "-", "dim" },
            best = s.best },
          sort = { who = b.who, pts = b.pts, kd = (s.k + s.d > 0) and kd or -1 },
          onClick = function() UI.selectTab("home") UI.showProfile(b.who) end,
        }
      end
      self.allTime.cols[2].width = math.max(150, w - (34 + 80 + 66 * 4 + 96))
      self.allTime:SetData(data)
      self.cnone:SetShown(#data == 0)
      self.cnone:SetText(L("No fights yet"))
    else
      self.desc:SetText(L("How you do against each enemy class, all time."))
      local who = UI.profileName()
      local list = Stats.classes(who)
      local top = 1
      for _, c in ipairs(list) do top = math.max(top, c.k, c.d) end
      local data = {}
      for _, c in ipairs(list) do
        local kd = c.k / math.max(1, c.d)
        data[#data + 1] = { cells = { cls = { T.className(c.class), c.class }, k = { c.k, c.k / top, "up" },
          d = { c.d, c.d / top, "death" }, kd = { string.format("%.2f", kd), T.kdKey(kd) } } }
      end
      self.classes.cols[1].width = math.max(150, w - 260 - 260 - 60)
      self.classes:SetData(data)
      self.cnone:SetShown(#data == 0)
      self.cnone:SetText(L("No fights yet"))
    end
  end
end

----------------------------------------------------------------------------------------------------
-- Friends
----------------------------------------------------------------------------------------------------

function UI.buildFriends(page)
  page.title, page.desc = T.heading(page)
  page.title:SetPoint("TOPLEFT", 14, -12)
  local box = T.card(page)
  page.addBox = box
  box:SetPoint("TOPLEFT", 14, -54) box:SetPoint("TOPRIGHT", -14, -54)
  box:SetHeight(44)
  page.input = T.input(box, 400, "")
  page.input:SetPoint("LEFT", 10, 0)
  page.input:SetPoint("RIGHT", box, "RIGHT", -110, 0)
  page.addBtn = T.button(box, "", nil, 26, "go")
  page.addBtn:SetPoint("RIGHT", -10, 0)
  local function add()
    local name = page.input:GetText()
    if name == "" then name = Core.unitName("target") or "" end
    local ok, msg = Core.addFriend(name)
    page.msg:SetText(msg or "")
    T.setColor(page.msg, ok and "up" or "dn")
    if ok then page.input:SetText("") end
    UI.refresh()
  end
  page.addBtn.onClick = add
  page.input.onEnter = add
  page.msg = T.text(page, 12, "dim")
  page.msg:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 2, -4)
  page.table = T.table(page, {
    { key = "who", title = function() return L("Name") end, kind = "who", width = 230, sort = true, desc = false },
    { key = "lvl", title = function() return L("Level") end, kind = "xp", width = 70, justify = "CENTER", sort = true },
    { key = "status", title = function() return L("Status") end, width = 120 },
    { key = "shares", title = function() return L("Shares kills") end, width = 140 },
    { key = "color", title = function() return L("Map colour") end, kind = "swatch", width = 110 },
    { key = "act", title = "", kind = "button", width = 130 },
  }, 31)
  page.table:SetPoint("TOPLEFT", 14, -122) page.table:SetPoint("RIGHT", -14, 0)
  page.help = T.card(page)
  page.help:SetPoint("BOTTOMLEFT", 14, 12) page.help:SetPoint("BOTTOMRIGHT", -14, 12)
  page.help:SetHeight(32)
  page.help.t = T.text(page.help, 12, "dim")
  page.help.t:SetPoint("LEFT", 10, 0)

  -- the colour palette (Change colour)
  local pal = T.box(page, "head", "btnE")
  page.pal = pal
  pal:SetSize(6 * 30 + 10, 34)
  pal:SetFrameLevel(page:GetFrameLevel() + 20)
  pal:Hide()
  pal.sw = {}
  for i, c in ipairs(DSD.MAP_COLORS) do
    local b = CreateFrame("Button", nil, pal)
    b:SetSize(26, 20)
    b:SetPoint("LEFT", 6 + (i - 1) * 30, 0)
    b.t = b:CreateTexture(nil, "ARTWORK") b.t:SetAllPoints() b.t:SetColorTexture(c[1], c[2], c[3], 1)
    T.border(b, "black")
    b:SetScript("OnClick", function()
      Core.S().mapColor = i
      pal:Hide()
      if DSD.Sync then DSD.Sync.statsChanged() end
      UI.refresh()
    end)
    pal.sw[i] = b
  end

  function page:Refresh()
    local w = UI.pageWidth() - 28
    self.title:SetText(L("Friends"))
    self.desc:SetText(L("Friends who also use DSD share their kills with you. No guild needed."))
    self.input:SetHint(L("Name of your friend, for example Kira Stonewell"))
    self.addBtn:SetLabel(L("Add friend"))
    self.help.t:SetText(T.color(L("A friend shows no kills?"), "gold") .. " " .. L("Both of you need DSD, and both need to add each other."))
    -- the fixed columns shrink when the profile is open, so the table never runs past the window
    local FIXED = { 70, 120, 140, 110, 130 }
    local sum = 0
    for _, v in ipairs(FIXED) do sum = sum + v end
    local k = math.min(1, (w - 150) / sum)
    for i, v in ipairs(FIXED) do self.table.cols[i + 1].width = math.floor(v * k) end
    self.table.cols[1].width = math.max(150, w - math.floor(sum * k))
    local me = Core.me()
    local prof = UI.profileName()
    local data = {}
    local function row(who, f)
      local c = DSDDB.chars[who] or {}
      local status, shares, act
      if who == me then
        status = { L("You"), "dim" }
        act = { L("Change colour"), onClick = function(b)
          pal:ClearAllPoints() pal:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -2) pal:SetShown(not pal:IsShown()) end }
      else
        if f.online then status = { L("Online"), "up" } elseif f.lastSeen then status = { UI.ago(f.lastSeen), "dim" }
        else status = { L("Not seen yet"), "dim" } end
        local major = tonumber(tostring(c.ver or ""):match("^(%d+)"))
        if not c.ver then shares = { L("Not yet"), "dim" }
        elseif major and major < 4 then shares = { L("Needs an update"), "mid" }
        else shares = { L("Yes"), "ink" } end
        act = { L("Remove"), kind = "quiet", onClick = function()
          local ok, why = Core.removeFriend(who)
          if not ok then UI.say(why) end
          if ui.prof == who then ui.prof = nil end
          UI.refresh()
        end }
      end
      data[#data + 1] = {
        cells = { who = { who, c.class }, lvl = { c.level or "-", (c.xp and c.xpMax and c.xpMax > 0) and c.xp / c.xpMax or nil },
          status = status, shares = shares, color = DSD.Map.colorOf(who), act = act },
        sort = { who = who, lvl = c.level or 0 },
        selected = UI.sideShown() and prof == who,
        onClick = function() UI.showProfile(who) end,
      }
    end
    row(me)
    for _, f in ipairs(Core.friendList()) do row(f.name, f) end
    self.table:SetData(data)
    -- old versions: a tip on "Needs an update"
    for _, r in ipairs(self.table.rows) do
      local cell = r.cells[4]
      T.tip(r, function()
        if r.data and r.data.cells.shares and r.data.cells.shares[1] == L("Needs an update") then
          return L("Needs an update"), L("Your friend uses an old version of DSD. Kills still arrive, the map does not.")
        end
      end)
      local _ = cell
    end
  end
end

----------------------------------------------------------------------------------------------------
-- First start: three quick choices
----------------------------------------------------------------------------------------------------

function UI.buildFirst(page)
  local box = CreateFrame("Frame", nil, page)
  box:SetSize(640, 440)
  box:SetPoint("CENTER", 0, 0)
  page.logo = box:CreateTexture(nil, "ARTWORK")
  page.logo:SetTexture(UI.MEDIA .. "Logo")
  page.logo:SetSize(54, 54)
  page.logo:SetPoint("TOP", 0, 0)
  page.title = T.text(box, 24, "gold", "CENTER")
  page.title:SetPoint("TOP", page.logo, "BOTTOM", 0, -6)
  page.suite = T.text(box, 11.5, "dim", "CENTER")
  page.suite:SetPoint("TOP", page.title, "BOTTOM", 0, -4)
  page.sub = T.text(box, 13, "dim", "CENTER")
  page.sub:SetPoint("TOP", page.suite, "BOTTOM", 0, -8)
  page.hLang = T.text(box, 13.5, "gold")
  page.hLang:SetPoint("TOPLEFT", 0, -140)
  page.lang = T.seg(box, { "English", "Deutsch" }, function(i)
    Core.S().lang = i == 2 and "de" or "en"
    UI.refresh()
  end)
  page.lang:SetPoint("TOPLEFT", page.hLang, "BOTTOMLEFT", 0, -6)
  page.hSay = T.text(box, 13.5, "gold")
  page.hSay:SetPoint("TOPLEFT", 0, -206)
  page.cards = {}
  local defs = { { "default", "Default", "Voice and popup for every call." },
    { "fbonly", "First blood only", "Only the first kill of the day." }, { "off", "Off", "No voice, no popup. DSD still counts." } }
  for i, d in ipairs(defs) do
    local b = UI.presetCard(box, 206, 70)
    b:SetPoint("TOPLEFT", (i - 1) * 217, -228)
    b.key, b.def = d[1], d
    b.onClick = function() DSD.Announce.setPreset(d[1]) UI.refresh() end
    page.cards[i] = b
  end
  page.hFriend = T.text(box, 13.5, "gold")
  page.hFriend:SetPoint("TOPLEFT", 0, -318)
  page.friend = T.input(box, 300, "")
  page.friend:SetPoint("TOPLEFT", page.hFriend, "BOTTOMLEFT", 0, -6)
  page.hint = T.text(box, 12, "dim")
  page.hint:SetPoint("BOTTOMLEFT", 0, 12)
  page.start = T.button(box, "", 120, 32, "go")
  page.start:SetPoint("BOTTOMRIGHT", 0, 4)
  page.start.label:SetFont(T.FONT, 15, "")
  page.start.onClick = function()
    local name = page.friend:GetText()
    if name and name ~= "" then
      local ok, msg = Core.addFriend(name)
      UI.say(msg)
    end
    Core.S().setupDone = true
    ui.first = false
    UI.pages.first:Hide()
    UI.say(L("DSD is ready. Type /dsd to open it."))
    UI.selectTab("home")
  end
  function page:Refresh()
    self.title:SetText(L("Welcome to DSD"))
    self.suite:SetText(DSD.Suite.text("partOf", DSD.lang()))
    self.sub:SetText(L("It counts your open-world kills and shares them with your friends. Three quick choices, done."))
    self.hLang:SetText(L("Language"))
    self.lang:Set(DSD.lang() == "de" and 2 or 1)
    self.hSay:SetText(L("How much should DSD say?"))
    local preset = Core.S().preset or "default"
    for _, b in ipairs(self.cards) do b:SetCard(L(b.def[2]), L(b.def[3]), preset == b.key) end
    self.hFriend:SetText(L("Add your first friend") .. " " .. T.color(L("(optional)"), "dim"))
    self.friend:SetHint(L("Name, for example Kira Stonewell"))
    self.hint:SetText(L("You can change all of this later in Settings."))
    self.start:SetLabel(L("Start"))
  end
end

function UI.startFirst()
  ui.first = true
  for key, p in pairs(UI.pages) do p:SetShown(key == "first") end
  UI.layout()
  UI.refresh()
end

-- a choice card (the presets): title, a dim line, a gold frame when picked
function UI.presetCard(parent, w, h)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  T.border(b, "line")
  b.t = T.text(b, 13.5, "ink") b.t:SetPoint("TOPLEFT", 10, -9)
  b.d = T.wrap(T.text(b, 12, "dim"), w - 20) b.d:SetPoint("TOPLEFT", b.t, "BOTTOMLEFT", 0, -4)
  b.d:SetJustifyV("TOP")
  b.hl = T.hover(b) b.hl:SetAllPoints()
  b.on = false
  function b:SetCard(title, desc, on)
    self.t:SetText(title) self.d:SetText(desc)
    self.on = on
    T.solid(self.bg, on and "sel" or "card")
    T.setBorder(self, on and "gold" or "line")
  end
  b:SetScript("OnClick", function(self) if self.onClick then self.onClick(self) end end)
  T.paint(function() b.hl:SetColorTexture(1, 1, 1, 0.05) T.solid(b.bg, b.on and "sel" or "card") end)
  return b
end

----------------------------------------------------------------------------------------------------
-- Add a fight by hand
----------------------------------------------------------------------------------------------------

local CLASS_LIST = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

function UI.buildManual()
  local p = T.box(ui.frame, "win", "edge")
  ui.manual = p
  p:SetSize(440, 250)
  p:SetPoint("CENTER", ui.frame, "CENTER", 0, 20)
  p:SetFrameLevel(ui.frame:GetFrameLevel() + 40)
  p:EnableMouse(true)
  p:Hide()
  p.title, p.desc = T.heading(p, 16)
  p.title:SetPoint("TOPLEFT", 14, -12)
  T.wrap(p.desc, 410)
  p.close = T.closeButton(p, 20)
  p.close:SetPoint("TOPRIGHT", -10, -10)
  p.close.onClick = function() p:Hide() end
  p.kind = "K"
  p.kinds = T.seg(p, { "Kill", "Death", "Assist" }, function(i) p.kind = ({ "K", "D", "A" })[i] end)
  p.kinds:SetPoint("TOPLEFT", 14, -72)
  p.name = T.input(p, 250, "")
  p.name:SetPoint("TOPLEFT", 14, -106)
  local opts = {}
  for i, c in ipairs(CLASS_LIST) do opts[i] = { c, T.className(c) } end
  p.cls = T.dropdown(p, 150, opts)
  p.cls:SetPoint("LEFT", p.name, "RIGHT", 8, 0)
  p.lvl = T.input(p, 70, "")
  p.lvl:SetPoint("TOPLEFT", 14, -140)
  p.lvl:SetNumeric(true)
  p.lvl:SetMaxLetters(2)
  p.msg = T.text(p, 12, "dim")
  p.msg:SetPoint("TOPLEFT", 14, -176)
  p.msg:SetWidth(410)
  p.add = T.button(p, "", 120, 28, "go")
  p.add:SetPoint("BOTTOMRIGHT", -14, 14)
  p.add.onClick = function()
    local rec, why = Core.addManual(p.kind, p.name:GetText(), p.cls:Key(), tonumber(p.lvl:GetText()))
    if rec then
      p.name:SetText("") p.lvl:SetText("")
      p:Hide()
      UI.say(L("Added. Your friends see it marked as added by hand."))
      UI.refresh()
    else
      p.msg:SetText(why or "")
      T.setColor(p.msg, "dn")
    end
  end
end

function UI.openManual()
  if not ui.frame then UI.create() end
  local p = ui.manual
  p.title:SetText(L("Add a fight by hand"))
  p.desc:SetText(L("For kills DSD could not see. Your friends see it marked as added by hand."))
  p.kinds:SetLabels({ L("Kill"), L("Death"), L("Assist") })
  p.kinds:Set(({ K = 1, D = 2, A = 3 })[p.kind] or 1)
  p.name:SetHint(L("Enemy, for example Grimtusk Bloodaxe"))
  p.lvl:SetHint(L("Level"))
  local opts = {}
  for i, c in ipairs(CLASS_LIST) do opts[i] = { c, T.className(c) } end
  p.cls:SetOptions(opts)
  local target = Core.unitName("target")
  if target and p.name:GetText() == "" and Core.call(UnitIsEnemy, "player", "target") == true then
    p.name:SetText(target)
    local _, c = Core.call(UnitClass, "target")
    if c then p.cls:SetKey(c) end
    local lv = Core.Num(Core.call(UnitLevel, "target"))
    if lv and lv > 0 then p.lvl:SetText(tostring(lv)) end
  end
  p.msg:SetText("")
  p.add:SetLabel(L("Add fight"))
  p:Show()
end

----------------------------------------------------------------------------------------------------
-- Minimap button
----------------------------------------------------------------------------------------------------

local function placeMinimap()
  local b = ui.minimap
  if not b or not Minimap then return end
  local a = math.rad(Core.S().minimapAngle or 200)
  local r = ((Minimap:GetWidth() or 140) / 2) + 10
  b:ClearAllPoints()
  b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

function UI.buildMinimap()
  if ui.minimap or not Minimap then return end
  local b = CreateFrame("Button", "DSDMinimapButton", Minimap)
  b:SetSize(31, 31)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local bg = b:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  bg:SetSize(20, 20)
  bg:SetPoint("TOPLEFT", 7, -5)
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(UI.MEDIA .. "Icon")
  icon:SetSize(18, 18)
  icon:SetPoint("TOPLEFT", 7, -6)
  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  b:SetScript("OnClick", function(_, button)
    if button == "RightButton" then UI.show(true) UI.selectTab("settings") else UI.show() end
  end)
  b:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local px, py = GetCursorPosition()
      local scale = Minimap:GetEffectiveScale()
      px, py = px / scale, py / scale
      Core.S().minimapAngle = math.deg(math.atan2(py - my, px - mx)) % 360
      placeMinimap()
    end)
  end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("DSD - " .. DSD.TAGLINE, 1, 0.82, 0)
    local s = Stats.summary(Core.me(), "today")
    GameTooltip:AddLine(L("Click to open. %d kills, %d deaths today.", s.k, s.d), 1, 1, 1, true)
    GameTooltip:AddLine(L("Right-click: settings. Drag: move the button."), 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function(self)
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
  end)
  ui.minimap = b
  placeMinimap()
end

function UI.applyMinimap()
  UI.buildMinimap()
  if not ui.minimap then return end
  if Core.S().minimap then ui.minimap:Show() placeMinimap() else ui.minimap:Hide() end
end
