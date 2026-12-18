-- DSD: Deal Some Death - the window: Dashboard | Fights | Friends | Settings, the Add Friend box, minimap button
-- Built from the DWD / AWA widgets (DSD_Widgets.lua) and looks (DSD_Style.lua) so it feels like the same suite.
local ADDON, DSD = ...
local Core, Style, UI, Announce = DSD.Core, DSD.Style, DSD.UI, DSD.Announce
local L = DSD.L

local ui = {}
UI.ui = ui
UI.MEDIA = "Interface\\AddOns\\DSD\\Media\\"
UI.W, UI.H = 900, 540          -- default and smallest size; drag the bottom-right corner to make it bigger
UI.MAX_W, UI.MAX_H = 1600, 1100
UI.PAGE_W, UI.PAGE_H = 862, 428   -- a page's size in the default window (the layouts grow from there)
UI.activeTab = "dashboard"
UI.pages = {}

----------------------------------------------------------------------------------------------------
-- Formatting
----------------------------------------------------------------------------------------------------

function UI.ago(t)
  if not t then return "--" end
  local d = time() - t
  if d < 0 then d = 0 end
  if d < 60 then return "just now" end
  if d < 3600 then return math.floor(d / 60) .. "m ago" end
  if d < 86400 then return math.floor(d / 3600) .. "h ago" end
  if d < 86400 * 7 then return math.floor(d / 86400) .. "d ago" end
  return UI.date(t)
end

local function ratio(s) return string.format("%.2f", Core.ratio(s)) end

local function className(c)
  return c and LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c] or c or "--"
end

local KIND = { K = "KILL", A = "ASSIST", D = "DEATH" }
local KIND_COLOR = { K = "emeraldTxt", A = "amberText", D = "redText" }

----------------------------------------------------------------------------------------------------
-- Window
----------------------------------------------------------------------------------------------------

local function inset() return Style.isClassic() and 11 or 1 end

function UI.savePosition()
  local f = ui.frame
  local point, _, relPoint, x, y = f:GetPoint(1)
  if point then DSDDB.position = { point = point, relPoint = relPoint, x = x, y = y } end
end

function UI.show(v)
  if not ui.frame then UI.create() end
  if v == nil then v = not ui.frame:IsShown() end
  if v then ui.frame:Show() UI.refresh() else ui.frame:Hide() end
end

function UI.selectTab(name)
  UI.activeTab = name
  ui.tabs:Select(name)
  for n, p in pairs(UI.pages) do
    if n == name then p.frame:Show() else p.frame:Hide() end
  end
  UI.refresh()
end

function UI.refresh()
  if not ui.frame or not ui.frame:IsShown() then return end
  local p = UI.pages[UI.activeTab]
  if p and p.refresh then p.refresh() end
end

local function layout()
  local f, pad = ui.frame, inset()
  ui.header:ClearAllPoints()
  ui.header:SetPoint("TOPLEFT", f, "TOPLEFT", pad, -pad)
  ui.header:SetPoint("TOPRIGHT", f, "TOPRIGHT", -pad, -pad)
  ui.content:ClearAllPoints()
  ui.content:SetPoint("TOPLEFT", ui.tabs, "BOTTOMLEFT", 0, -4)
  ui.content:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -pad - 8, pad + 8)
end

function UI.create()
  if ui.frame then return ui.frame end
  local template = BackdropTemplateMixin and "BackdropTemplate" or nil
  local f = Style.panel("Frame", "DSDMainFrame", UIParent, "app", template)
  local size = DSDDB.size
  if type(size) == "table" and tonumber(size.w) and tonumber(size.h) then
    f:SetSize(math.max(UI.W, math.min(UI.MAX_W, size.w)), math.max(UI.H, math.min(UI.MAX_H, size.h)))
  else
    f:SetSize(UI.W, UI.H)
  end
  f:SetFrameStrata("DIALOG")
  if f.SetResizable then f:SetResizable(true) end
  if f.SetResizeBounds then f:SetResizeBounds(UI.W, UI.H, UI.MAX_W, UI.MAX_H)
  elseif f.SetMinResize then f:SetMinResize(UI.W, UI.H) if f.SetMaxResize then f:SetMaxResize(UI.MAX_W, UI.MAX_H) end end
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetClampedToScreen(true)
  f:SetScript("OnDragStart", function(self) self:StartMoving() end)
  f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() UI.savePosition() end)
  local p = DSDDB.position
  if type(p) == "table" and p.point then
    f:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  end
  -- resize grip, bottom right
  local grip = CreateFrame("Button", nil, f)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
  grip:SetFrameLevel(f:GetFrameLevel() + 30)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function()
    f:StopMovingOrSizing()
    DSDDB.size = { w = math.floor(f:GetWidth() + 0.5), h = math.floor(f:GetHeight() + 0.5) }
    UI.savePosition()
    UI.refresh()
  end)
  ui.grip = grip
  f:Hide()
  tinsert(UISpecialFrames, "DSDMainFrame")     -- ESC closes the dashboard
  ui.frame = f

  -- header
  local h = Style.panel("Frame", nil, f, "header")
  h:SetHeight(46)
  ui.header = h
  local icon = h:CreateTexture(nil, "ARTWORK")
  icon:SetSize(34, 34)
  icon:SetPoint("LEFT", h, "LEFT", 8, 0)
  icon:SetTexture(UI.MEDIA .. "Icon")
  local title = Style.text(h, 16, "amberText")
  title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -2)
  title:SetText("DSD")
  local tag = Style.text(h, 12, "textPri")
  tag:SetPoint("LEFT", title, "RIGHT", 8, -1)
  tag:SetText("— " .. DSD.TAGLINE)
  local sub = Style.text(h, 10, "textMuted")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
  sub:SetText("World PvP kills, rumbles and friends  ·  /dsd  ·  v" .. DSD.VERSION)

  local close = UI.button(h, 26, 26, nil, "dangerHover")
  close:SetLabel("X")
  close:SetPoint("RIGHT", h, "RIGHT", -8, 0)
  close:SetScript("OnClick", function() UI.show(false) end)
  close:SetTooltip("Close (/dsd opens it again)")
  local add = UI.button(h, 110, 26, "+ Add Friend", "emerald")
  add:SetPoint("RIGHT", close, "LEFT", -8, 0)
  add:SetScript("OnClick", function() UI.openAddFriend() end)
  add:SetTooltip("Add a friend's character. They need DSD too.")

  ui.tabs = UI.tabBar(f, {
    { key = "Dashboard", value = "dashboard" },
    { key = "Fights", value = "fights" },
    { key = "Highlights", value = "highlights" },
    { key = "Friends", value = "friends" },
    { key = "Settings", value = "settings" },
  }, 110, 24, function(v) UI.selectTab(v) end)
  ui.tabs:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 8, -8)

  ui.content = Style.panel("Frame", nil, f, "well")
  layout()

  UI.buildDashboard()
  UI.buildFights()
  UI.buildHighlights()
  UI.buildFriends()
  UI.buildSettings()
  UI.buildAddFriend()
  UI.buildManual()
  UI.buildProfile()
  UI.buildCalendar()

  Style.onSkinChanged(layout)
  Core.onChange(UI.refresh)
  UI.selectTab(UI.activeTab)
  return f
end

local function newPage(name, refresh)
  local p = CreateFrame("Frame", nil, ui.content)
  p:SetPoint("TOPLEFT", ui.content, "TOPLEFT", 10, -10)
  p:SetPoint("BOTTOMRIGHT", ui.content, "BOTTOMRIGHT", -10, 10)
  p:Hide()
  UI.pages[name] = { frame = p, refresh = refresh }
  -- pages adapt to the window size: page.layout(width, height) when it has one
  p:SetScript("OnSizeChanged", function(_, w, h)
    local pg = UI.pages[name]
    if pg.layout and w and h and w > 0 and h > 0 then pg.layout(w, h) end
  end)
  return UI.pages[name]
end

----------------------------------------------------------------------------------------------------
-- Days: the dashboard and the fights list show all time (UI.day = nil) or one day ("YYYY-MM-DD")
----------------------------------------------------------------------------------------------------

UI.day = nil
local navs = {}

function UI.dayLabel(day)
  if not day then return "All time" end
  if day == Core.today() then return "Today" end
  local y, m, d = day:match("^(%d+)-(%d+)-(%d+)$")
  local t = time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 })
  if Core.dayKey(time() - 86400) == day then return "Yesterday" end
  return date("%a %d %b %Y", t)
end

function UI.setDay(day)
  UI.day = day
  UI.refresh()
end

-- step through: All time -> today -> yesterday -> ... (only days with records) -> All time
function UI.stepDay(dir)
  local days = Core.days()
  local list = { false }
  for _, d in ipairs(days) do list[#list + 1] = d end
  local idx = 1
  for i, d in ipairs(list) do if d == (UI.day or false) then idx = i end end
  idx = idx + dir
  if idx < 1 then idx = #list elseif idx > #list then idx = 1 end
  UI.setDay(list[idx] or nil)
end

-- "<  Today  >  Calendar" row; returns the frame (its refresh() updates the label)
function UI.dayNav(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(334, 22)
  local prev = UI.button(f, 22, 20, nil, "slate")
  prev:SetLabel("<")
  prev:SetPoint("LEFT", f, "LEFT", 0, 0)
  prev:SetTooltip("Previous day")
  local label = Style.text(f, 12, "amberText")
  label:SetPoint("LEFT", prev, "RIGHT", 6, 0)
  label:SetWidth(122)
  label:SetJustifyH("CENTER")
  local nxt = UI.button(f, 22, 20, nil, "slate")
  nxt:SetLabel(">")
  nxt:SetPoint("LEFT", label, "RIGHT", 6, 0)
  nxt:SetTooltip("Next day")
  local cal = UI.button(f, 80, 20, "Calendar", "slate")
  cal:SetPoint("LEFT", nxt, "RIGHT", 6, 0)
  local all = UI.button(f, 66, 20, "All time", "slate")
  all:SetPoint("LEFT", cal, "RIGHT", 4, 0)
  -- "<" goes back in time (older days), ">" forward towards today and then All time
  prev:SetScript("OnClick", function() UI.stepDay(1) end)
  nxt:SetScript("OnClick", function() UI.stepDay(-1) end)
  cal:SetScript("OnClick", function() UI.openCalendar() end)
  all:SetScript("OnClick", function() UI.setDay(nil) end)
  function f.refresh()
    label:SetText(UI.dayLabel(UI.day))
    all:SetSelected(UI.day == nil)
  end
  navs[#navs + 1] = f
  return f
end

-- a month grid: each day shows the friend group's kills; click a day to open it
function UI.buildCalendar()
  local template = BackdropTemplateMixin and "BackdropTemplate" or nil
  local c = Style.panel("Frame", "DSDCalendar", ui.frame, "app", template)
  c:SetSize(330, 312)
  c:SetPoint("TOP", ui.frame, "TOP", 0, -70)
  c:SetFrameLevel(ui.frame:GetFrameLevel() + 40)
  c:EnableMouse(true)
  c:Hide()
  ui.calendar = c
  local now = date("*t", time())
  c.year, c.month = now.year, now.month
  local prev = UI.button(c, 24, 22, nil, "slate")
  prev:SetLabel("<")
  prev:SetPoint("TOPLEFT", c, "TOPLEFT", 14, -14)
  local nxt = UI.button(c, 24, 22, nil, "slate")
  nxt:SetLabel(">")
  nxt:SetPoint("TOPRIGHT", c, "TOPRIGHT", -44, -14)
  local close = UI.button(c, 24, 22, nil, "dangerHover")
  close:SetLabel("X")
  close:SetPoint("TOPRIGHT", c, "TOPRIGHT", -14, -14)
  close:SetScript("OnClick", function() c:Hide() end)
  local title = Style.text(c, 13, "amberText")
  title:SetPoint("TOP", c, "TOP", -15, -18)
  local WD = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" }
  local CW, CH = 42, 36
  for i, n in ipairs(WD) do
    local fs = Style.text(c, 9.5, "textMuted")
    fs:SetPoint("TOPLEFT", c, "TOPLEFT", 14 + (i - 1) * CW, -46)
    fs:SetWidth(CW - 2)
    fs:SetJustifyH("CENTER")
    fs:SetText(n)
  end
  c.cells = {}
  for i = 1, 42 do
    local col, row = (i - 1) % 7, math.floor((i - 1) / 7)
    local b = Style.panel("Button", nil, c, "card")
    b:SetSize(CW - 2, CH - 2)
    b:SetPoint("TOPLEFT", c, "TOPLEFT", 14 + col * CW, -60 - row * CH)
    b.num = Style.text(b, 10, "textSec")
    b.num:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -3)
    b.kills = Style.text(b, 11, "emeraldTxt")
    b.kills:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -4, 4)
    b:SetScript("OnClick", function(self)
      if self.day then UI.setDay(self.day) c:Hide() end
    end)
    b:SetScript("OnEnter", function(self)
      if not self.day or not GameTooltip then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(UI.dayLabel(self.day), 1, 0.82, 0)
      local fb = Core.firstBlood(self.day)
      if fb then GameTooltip:AddLine("First blood: " .. fb.who .. " on " .. (fb.foe or "?"), 1, 0.3, 0.3) end
      local kda = Core.kda(self.day)
      for who, st in pairs(kda) do
        GameTooltip:AddLine(string.format("%s  K %d  D %d  A %d", who, st.k, st.d, st.a), 1, 1, 1)
      end
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
      if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    c.cells[i] = b
  end
  local hint = Style.text(c, 9.5, "textMuted")
  hint:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 14, 12)
  hint:SetText("Green: kills by you and your friends that day. Days run midnight to midnight.")
  hint:SetWidth(300)
  hint:SetJustifyH("LEFT")

  function c.refresh()
    title:SetText(date("%B %Y", time({ year = c.year, month = c.month, day = 1, hour = 12 })))
    local first = date("*t", time({ year = c.year, month = c.month, day = 1, hour = 12 }))
    local offset = (first.wday + 5) % 7                       -- Monday first
    local last = date("*t", time({ year = c.year, month = c.month + 1, day = 0, hour = 12 })).day
    local kills = {}
    for _, r in pairs(DSDDB.records) do
      if r.kind == "K" and r.t and not r.removed then local d = Core.dayKey(r.t) kills[d] = (kills[d] or 0) + 1 end
    end
    local today = Core.today()
    for i, b in ipairs(c.cells) do
      local dnum = i - offset
      if dnum >= 1 and dnum <= last then
        local key = string.format("%04d-%02d-%02d", c.year, c.month, dnum)
        b.day = key
        b:Show()
        b.num:SetText(dnum)
        b.kills:SetText(kills[key] and tostring(kills[key]) or "")
        if key == UI.day then Style.setHighlight(b, "amberText")
        elseif key == today then Style.setHighlight(b, "borderWin")
        else Style.setHighlight(b, nil) end
      else
        b.day = nil
        b:Hide()
      end
    end
  end
  prev:SetScript("OnClick", function()
    c.month = c.month - 1
    if c.month < 1 then c.month, c.year = 12, c.year - 1 end
    c.refresh()
  end)
  nxt:SetScript("OnClick", function()
    c.month = c.month + 1
    if c.month > 12 then c.month, c.year = 1, c.year + 1 end
    c.refresh()
  end)
end

function UI.openCalendar()
  local c = ui.calendar
  if UI.day then
    local y, m = UI.day:match("^(%d+)-(%d+)")
    c.year, c.month = tonumber(y), tonumber(m)
  end
  c.refresh()
  c:Show()
end

local function refreshNavs()
  for _, n in ipairs(navs) do n.refresh() end
  if ui.calendar and ui.calendar:IsShown() then ui.calendar.refresh() end
end

----------------------------------------------------------------------------------------------------
-- Dashboard: your K / D / A and every character (you and your friends)
----------------------------------------------------------------------------------------------------

function UI.buildDashboard()
  local page = newPage("dashboard")
  local p = page.frame
  local cards = {}
  local CARDS = { { "KILLS", "emeraldTxt" }, { "DEATHS", "redText" }, { "ASSISTS", "amberText" },
    { "KDA", "textPri" }, { "STREAK / BEST", "amberText" }, { "RUMBLES", "textPri" } }
  local cw = 118
  for i, c in ipairs(CARDS) do
    local card = Style.panel("Frame", nil, p, "card")
    card:SetSize(cw, 54)
    card:SetPoint("TOPLEFT", p, "TOPLEFT", (i - 1) * (cw + 6), 0)
    card.cap = UI.label(card, c[1], 9.5, "textMuted")
    card.cap:SetPoint("TOPLEFT", card, "TOPLEFT", 8, -7)
    card.val = Style.text(card, 19, c[2])
    card.val:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 8, 7)
    cards[i] = card
  end

  local nav = UI.dayNav(p)
  nav:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -64)
  local fbLine = Style.text(p, 10.5, "textSec")
  fbLine:SetPoint("LEFT", nav, "LEFT", 380, 0)
  fbLine:SetWidth(250)
  fbLine:SetJustifyH("LEFT")
  if fbLine.SetWordWrap then fbLine:SetWordWrap(false) end
  local sync = UI.button(p, 90, 20, "Sync now", "slate")
  sync:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -64)
  sync:SetScript("OnClick", function()
    if DSD.Sync then DSD.Sync.forceAll() end
    UI.say("Asking your friends for their kills and stats.")
  end)

  local function xpPct(it)
    return (it.c.xp and it.c.xpMax and it.c.xpMax > 0) and (it.c.xp / it.c.xpMax) or nil
  end
  local function best(it) return UI.day and (it.s.best or 0) or (DSDDB.best[it.name] or 0) end
  local function status(it)
    if it.me or (it.f and it.f.online) then return 2e12 end
    if it.alt then return it.c.seen or 0 end
    return it.f and it.f.lastSeen or nil
  end
  local COLS = { { w = 196, key = "Character", sort = function(it) return it.name end },
    { w = 50, key = "KDA", justify = "CENTER", sort = function(it) return Core.ratio(it.s) end },
    { w = 38, key = "Lv", justify = "CENTER", sort = function(it) return it.c.level end },
    { w = 62, key = "XP", justify = "CENTER", sort = xpPct },
    { w = 84, key = "Class", sort = function(it) return it.c.class and className(it.c.class) or nil end },
    { w = 40, key = "K", justify = "CENTER", sort = function(it) return it.s.k end },
    { w = 40, key = "D", justify = "CENTER", sort = function(it) return it.s.d end },
    { w = 40, key = "A", justify = "CENTER", sort = function(it) return it.s.a end },
    { w = 44, key = "Best", justify = "CENTER", sort = best },
    { w = 52, key = "iLvl", justify = "CENTER", sort = function(it) return it.c.ilvl end },
    { w = 96, key = "Status", sort = status } }
  local lst = UI.list(p, 40, 21, COLS, {
    header = true,
    arrowsBelow = true,          -- above the list sits the Sync now button
    onRowCreated = function(row)
      -- the profile button: a small person icon at the end of the name column
      local pb = CreateFrame("Button", nil, row)
      pb:SetSize(16, 16)
      pb:SetPoint("LEFT", row, "LEFT", 4 + 196 - 22, 0)
      local tex = pb:CreateTexture(nil, "ARTWORK")
      tex:SetAllPoints()
      tex:SetTexture("Interface\\FriendsFrame\\UI-Toast-FriendOnlineIcon")
      tex:SetVertexColor(0.95, 0.8, 0.45)
      local hl = pb:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints()
      hl:SetTexture("Interface\\FriendsFrame\\UI-Toast-FriendOnlineIcon")
      hl:SetBlendMode("ADD")
      pb:SetScript("OnClick", function() if row.item then UI.openProfile(row.item.name) end end)
      pb:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Profile", 1, 0.82, 0)
        GameTooltip:AddLine("Who they killed and who killed them most, classes, levels.", 1, 1, 1, true)
        GameTooltip:Show()
      end)
      pb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      row.profile = pb
      row.cells[1]:SetWidth(196 - 28)
    end,
    render = function(row, it)
      local c = row.cells
      c[1]:SetText(Announce.classColored(it.name, it.c.class) .. (it.me and "  |cff94a3b8(you)|r" or it.alt and "  |cff94a3b8(your alt)|r" or "")
        .. (it.fb and "  |cffff4040FB|r" or ""))
      c[2]:SetText(ratio(it.s))
      c[3]:SetText(it.c.level or "--")
      c[4]:SetText(xpPct(it) and string.format("%d%%", xpPct(it) * 100) or "--")
      c[5]:SetText(className(it.c.class))
      c[6]:SetText(it.s.k) c[7]:SetText(it.s.d) c[8]:SetText(it.s.a)
      c[9]:SetText(best(it))
      c[10]:SetText(it.c.ilvl or "--")
      if it.me then c[11]:SetText("|cff34d399online|r")
      elseif it.alt then c[11]:SetText(it.c.seen and ("played " .. UI.ago(it.c.seen)) or "your alt")
      elseif it.f and it.f.online then c[11]:SetText("|cff34d399online|r")
      elseif it.f and it.f.lastSeen then c[11]:SetText(UI.ago(it.f.lastSeen))
      else c[11]:SetText("|cff64748bnot connected|r") end
    end,
    tooltip = function(it)
      local c = it.c
      local lines = { it.name }
      if c.guild then lines[#lines + 1] = "<" .. c.guild .. ">" end
      if c.xp and c.xpMax then lines[#lines + 1] = string.format("XP: %s / %s", c.xp, c.xpMax) end
      if c.hk then lines[#lines + 1] = "Honorable kills (game): " .. c.hk end
      lines[#lines + 1] = string.format("K %d  D %d  A %d  ·  rumbles %d", it.s.k, it.s.d, it.s.a, it.s.rumbles)
      if c.ver then lines[#lines + 1] = "DSD " .. c.ver end
      return table.concat(lines, "\n")
    end,
  })
  lst:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -88)
  lst:SetPoint("RIGHT", p, "RIGHT", 0, 0)
  lst:SetVisibleRows(11)
  page.layout = function(w, h) lst:SetVisibleRows(11 + math.floor((h - UI.PAGE_H) / 21)) end

  -- first start: nobody to show yet
  local empty = Style.panel("Frame", nil, lst, "card")
  empty:SetPoint("TOPLEFT", lst, "TOPLEFT", 40, -(21 * 2 + 20))
  empty:SetPoint("RIGHT", lst, "RIGHT", -40, 0)
  empty:SetHeight(150)
  empty:SetFrameLevel(lst:GetFrameLevel() + 5)
  local et = Style.text(empty, 15, "amberText")
  et:SetPoint("TOP", empty, "TOP", 0, -18)
  et:SetText("No friends connected yet")
  local eb = Style.text(empty, 11, "textSec")
  eb:SetPoint("TOP", et, "BOTTOM", 0, -8)
  eb:SetWidth(520)
  eb:SetText("Add the characters of your friends who also run DSD. Their kills, deaths, assists, levels and XP "
    .. "show up here, and you see their kill streaks pop up live while you play.")
  local eadd = UI.button(empty, 160, 28, "+ Add Friend", "emerald")
  eadd:SetPoint("BOTTOM", empty, "BOTTOM", 0, 16)
  eadd:SetScript("OnClick", function() UI.openAddFriend() end)

  page.refresh = function()
    Core.updateSelf()
    refreshNavs()
    local day = UI.day
    local kda = Core.kda(day)
    local me = Core.me()
    local zero = { k = 0, d = 0, a = 0, rumbles = 0, best = 0 }
    local mine = kda[me] or zero
    cards[1].val:SetText(mine.k)
    cards[2].val:SetText(mine.d)
    cards[3].val:SetText(mine.a)
    cards[4].val:SetText(ratio(mine))
    if day then
      UI.plain(cards[5].cap, "BEST STREAK")
      cards[5].val:SetText(mine.best or 0)
    else
      UI.plain(cards[5].cap, "STREAK / BEST")
      cards[5].val:SetText(Core.myStreak() .. " / " .. (DSDDB.best[me] or 0))
    end
    cards[6].val:SetText(mine.rumbles)
    local fb = Core.firstBlood(day or Core.today())
    if fb then
      fbLine:SetText("|cffff4040First blood|r " .. (day and "" or "today ") .. date("%H:%M", fb.t) .. ": "
        .. fb.who .. " on " .. Announce.classColored(fb.foe or "?", fb.fc))
    else
      fbLine:SetText(day and "No first blood that day" or "No first blood yet today")
    end
    local data = { { name = me, me = true, c = DSDDB.chars[me] or {}, s = kda[me] or zero } }
    for _, name in ipairs(Core.alts()) do
      data[#data + 1] = { name = name, alt = true, c = DSDDB.chars[name] or {}, s = kda[name] or zero }
    end
    local friends = Core.friendList()
    for _, fr in ipairs(friends) do
      if not Core.isOwn(fr.name) then
      data[#data + 1] = { name = fr.name, f = fr, c = DSDDB.chars[fr.name] or {}, s = kda[fr.name] or zero }
      end
    end
    if day then
      for _, it in ipairs(data) do it.fb = fb and fb.who == it.name end
      table.sort(data, function(a, b)
        if a.s.k ~= b.s.k then return a.s.k > b.s.k end
        if Core.ratio(a.s) ~= Core.ratio(b.s) then return Core.ratio(a.s) > Core.ratio(b.s) end
        return a.name < b.name
      end)
    end
    lst:SetData(data, true)
    if #friends == 0 and #Core.alts() == 0 then empty:Show() else empty:Hide() end
  end
end

----------------------------------------------------------------------------------------------------
-- Fights: every kill, death and assist, with who was in the fight
----------------------------------------------------------------------------------------------------

function UI.buildFights()
  local page = newPage("fights")
  local p = page.frame
  local filter = "all"
  local selected

  local bar = UI.tabBar(p, {
    { key = "All", value = "all" }, { key = "Mine", value = "mine" },
    { key = "Friends", value = "friends" }, { key = "Rumbles", value = "rumbles" },
  }, 80, 20, function(v) filter = v UI.refresh() end)
  bar:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
  bar:Select("all")
  local nav = UI.dayNav(p)
  nav:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)

  local COLS = { { w = 72, key = "When", sort = function(r) return r.t end },
    { w = 112, key = "Who", sort = function(r) return r.who end },
    { w = 54, key = "Event", sort = function(r) return KIND[r.kind] or r.kind end },
    { w = 126, key = "Enemy", sort = function(r) return r.foe end },
    { w = 60, key = "Fight", justify = "CENTER", sort = function(r) return 1 + #(r.allies or {}) + math.max(#(r.enemies or {}), 1) end } }
  local lst = UI.list(p, 50, 21, COLS, {
    header = true,
    render = function(row, r)
      local c = row.cells
      c[1]:SetText(UI.ago(r.t))
      c[2]:SetText(r.who or "?")
      local fb = r.kind == "K" and r.t and Core.firstBlood(Core.dayKey(r.t))
      c[3]:SetText(((fb and fb.id == r.id) and "FIRST" or (KIND[r.kind] or r.kind)) .. (r.man and "*" or ""))
      Style.setColor(c[3], KIND_COLOR[r.kind] or "textPri")
      c[4]:SetText(Announce.classColored(r.foe or "?", r.fc))
      c[5]:SetText(r.rumble and string.format("|cfffcd34d%dv%d|r", 1 + #(r.allies or {}), #(r.enemies or {})) or "1v1")
      if r == selected then Style.setRole(row, "rowSel") else Style.setRole(row, (row.index % 2 == 0) and "rowEven" or "rowOdd") end
    end,
    onClick = function(r) selected = r UI.refresh() end,
  })
  lst:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -58)
  lst:SetWidth(440)
  lst:SetVisibleRows(15)

  -- search: any word of a player name, enemy, zone, class or event ("rogue", "hillsbrad", "assist")
  local search = Style.panel("EditBox", nil, p, "track")
  search.noOpacity = true
  Style.applyPanel(search)
  search:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -28)
  search:SetSize(300, 22)
  search:SetAutoFocus(false)
  search:SetMaxLetters(40)
  search:SetTextInsets(6, 22, 0, 0)
  search:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "")
  search:SetTextColor(1, 1, 1, 1)
  local hint = Style.text(search, 11, "textMuted")
  hint:SetPoint("LEFT", search, "LEFT", 7, 0)
  hint:SetText("Search fights: name, enemy, zone, class ...")
  local clear = UI.button(search, 18, 18, nil, "slate")
  clear:SetLabel("x")
  clear:SetPoint("RIGHT", search, "RIGHT", -2, 0)
  clear:Hide()
  UI.fightSearch = ""
  search:SetScript("OnTextChanged", function(self)
    UI.fightSearch = (self:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if UI.fightSearch == "" then hint:Show() clear:Hide() else hint:Hide() clear:Show() end
    UI.refresh()
  end)
  search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  clear:SetScript("OnClick", function() search:SetText("") search:ClearFocus() end)
  page.search = search

  page.layout = function(w, h)
    lst:SetWidth(440 + math.floor(math.max(0, w - UI.PAGE_W) * 0.4))
    search:SetWidth(300 + math.floor(math.max(0, w - UI.PAGE_W) * 0.4))
    lst:SetVisibleRows(15 + math.floor((h - UI.PAGE_H) / 21))
  end
  lst:SetEmptyText("No world PvP yet. Kills, deaths and assists out in the world land here.")
  local star = Style.text(p, 9.5, "textMuted")
  star:SetPoint("TOPLEFT", lst, "BOTTOMLEFT", 0, -4)
  star:SetText("* added by hand (manual entry)")

  -- detail
  local d = Style.panel("Frame", nil, p, "card")
  d:SetPoint("TOPLEFT", lst, "TOPRIGHT", 8, 0)
  d:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 0, 0)
  d.title = Style.text(d, 16, "amberText")
  d.title:SetPoint("TOPLEFT", d, "TOPLEFT", 12, -12)
  d.body = Style.text(d, 11, "textPri")
  d.body:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -10)
  d.body:SetPoint("RIGHT", d, "RIGHT", -12, 0)
  d.body:SetJustifyH("LEFT")
  d.body:SetJustifyV("TOP")
  if d.body.SetSpacing then d.body:SetSpacing(3) end

  -- one line per player: name in class colour, then level and class ("Lv 34 Warrior")
  local function roster(t, info, fallback)
    local out = {}
    for _, n in ipairs(t or {}) do
      local x = info and info[n] or {}
      local extra = {}
      if x.l and x.l > 0 then extra[#extra + 1] = "Lv " .. x.l end
      if x.c then extra[#extra + 1] = className(x.c) end
      out[#out + 1] = "  " .. Announce.classColored(n, x.c)
        .. (#extra > 0 and ("  |cff94a3b8" .. table.concat(extra, " ") .. "|r") or "")
    end
    if #out == 0 then return fallback or "  none seen" end
    return table.concat(out, "\n")
  end

  local function detail(r)
    if not r then
      d.title:SetText("Fight details")
      d.body:SetText("|cff94a3b8Click a fight on the left.\n\nDSD notes every player around you in a fight: "
        .. "enemies, and friendly players who were fighting too. More than you against one enemy is a rumble.|r")
      return
    end
    local enemies = r.enemies or {}
    local allies = r.allies or {}
    local fightType = r.rumble and string.format("|cfffcd34dRumble|r: %d vs %d", 1 + #allies, #enemies) or "1v1"
    local lines = {}
    if r.kind == "K" then
      d.title:SetText(r.who .. " killed " .. (r.foe or "?"))
      lines[#lines + 1] = "Killing blow: " .. r.who
    elseif r.kind == "A" then
      d.title:SetText(r.who .. " assisted on " .. (r.foe or "?"))
      lines[#lines + 1] = "Killing blow: " .. (r.by or "someone else")
    else
      d.title:SetText(r.who .. " was slain")
      lines[#lines + 1] = "Killed by: " .. Announce.classColored(r.foe or "?", r.fc)
    end
    lines[#lines + 1] = "Enemy: " .. Announce.foeText(r)
    lines[#lines + 1] = "Where: " .. (r.z or "?") .. (r.sub and r.sub ~= "" and (" - " .. r.sub) or "")
    lines[#lines + 1] = "When: " .. UI.date(r.t) .. "  (" .. UI.ago(r.t) .. ")"
    lines[#lines + 1] = "Fight: " .. fightType
    local fb = r.kind == "K" and r.t and Core.firstBlood(Core.dayKey(r.t))
    if fb and fb.id == r.id then lines[#lines + 1] = "|cffff4040First blood of " .. UI.dayLabel(Core.dayKey(r.t)) .. "|r" end
    if r.kind == "K" and r.st then
      lines[#lines + 1] = string.format("Streak: %d  ·  kills in a row: %d", r.st, r.mk or 1)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "|cff34d399On " .. r.who .. "'s side (fighting):|r"
    lines[#lines + 1] = "  " .. r.who .. (#allies > 0 and ("\n" .. roster(allies, r.info)) or "")
    lines[#lines + 1] = ""
    lines[#lines + 1] = string.format("|cfff87171Enemies around (%d):|r", math.max(#enemies, 1))
    local info = r.info or {}
    if r.foe and not info[r.foe] and (r.fc or r.fl) then info[r.foe] = { c = r.fc, l = r.fl } end
    lines[#lines + 1] = roster(#enemies > 0 and enemies or { r.foe or "?" }, info)
    if r.man then
      lines[#lines + 1] = ""
      lines[#lines + 1] = "|cfffcd34dManual entry: " .. r.who .. " added this by hand.|r"
    end
    if r.via then
      lines[#lines + 1] = ""
      lines[#lines + 1] = "|cff64748bReceived from " .. r.via .. " (relayed)|r"
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "|cff64748b" .. r.id .. "|r"
    d.body:SetText(table.concat(lines, "\n"))
  end

  page.refresh = function()
    local me = Core.me()
    refreshNavs()
    local day = UI.day
    local data = Core.records(function(r)
      if day and not (r.t and Core.dayKey(r.t) == day) then return false end
      if filter == "mine" and r.who ~= me then return false end
      if filter == "friends" and r.who == me then return false end
      if filter == "rumbles" and not r.rumble then return false end
      if UI.fightSearch ~= "" and not UI.fightMatches(r, UI.fightSearch) then return false end
      return true
    end)
    lst:SetData(data, true)
    detail(selected)
  end
end

----------------------------------------------------------------------------------------------------
-- Highlights: the day's first blood, who is on a streak right now, the biggest rumbles and other records
----------------------------------------------------------------------------------------------------

function UI.buildHighlights()
  local page = newPage("highlights")
  local p = page.frame

  local function box(title, color, x, y, w, hgt)
    local b = Style.panel("Frame", nil, p, "card")
    b:SetSize(w, hgt)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", x, y)
    b.cap = UI.label(b, title, 9.5, color)
    b.cap:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -8)
    b.body = Style.text(b, 11, "textPri")
    b.body:SetPoint("TOPLEFT", b.cap, "BOTTOMLEFT", 0, -6)
    b.body:SetPoint("RIGHT", b, "RIGHT", -10, 0)
    b.body:SetJustifyH("LEFT")
    b.body:SetJustifyV("TOP")
    if b.body.SetSpacing then b.body:SetSpacing(2) end
    return b
  end

  local GAP = 8
  local fb = box("FIRST BLOOD TODAY", "redText", 0, 0, 100, 62)
  local boxes = {
    streaks = box("ON A KILL STREAK NOW", "amberText", 0, 0, 100, 100),
    rumble = box("BIGGEST RUMBLE", "amberText", 0, 0, 100, 100),
    killers = box("TOP KILLERS TODAY", "emeraldTxt", 0, 0, 100, 100),
    longest = box("LONGEST KILL STREAK", "amberText", 0, 0, 100, 100),
    hunted = box("MOST HUNTED ENEMY", "emeraldTxt", 0, 0, 100, 100),
    nemesis = box("NEMESIS (KILLED US MOST)", "redText", 0, 0, 100, 100),
    manual = box("MANUAL CHANGES (ADDED OR REMOVED BY HAND)", "amberText", 0, 0, 100, 76),
  }
  local GRID = { { "streaks", "rumble" }, { "killers", "longest" }, { "hunted", "nemesis" } }
  local manualLines = 4
  page.layout = function(w, h)
    local W = math.floor((w - GAP) / 2)
    local manualH = 76 + math.max(0, math.floor((h - UI.PAGE_H) / 3))
    local H = math.floor((h - 70 - manualH - 3 * GAP) / 3)
    fb:SetSize(w, 62)
    for row, pair in ipairs(GRID) do
      for col, key in ipairs(pair) do
        local b = boxes[key]
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", p, "TOPLEFT", (col - 1) * (W + GAP), -70 - (row - 1) * (H + GAP))
        b:SetSize(W, H)
      end
    end
    boxes.manual:ClearAllPoints()
    boxes.manual:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -70 - 3 * (H + GAP))
    boxes.manual:SetSize(w, manualH)
    manualLines = math.max(4, math.floor((manualH - 26) / 13))
  end
  page.layout(UI.PAGE_W, UI.PAGE_H)

  local function who(name)
    return Announce.classColored(name, (DSDDB.chars[name] or {}).class)
  end
  local function muted(t) return "|cff94a3b8" .. t .. "|r" end
  local function top(list, fmt, n)
    local out = {}
    for i = 1, math.min(n or 4, #list) do out[#out + 1] = fmt(i, list[i]) end
    return out
  end
  local function rumbleLine(label, c)
    if not c then return label .. muted("none yet") end
    local r = c.r
    local verb = r.kind == "K" and (" killed " .. Announce.classColored(r.foe or "?", r.fc)) or (" died to " ..
      Announce.classColored(r.foe or "?", r.fc))
    return label .. string.format("|cfffcd34d%d players|r (%d vs %d)  ", c.n, 1 + #(r.allies or {}),
      math.max(#(r.enemies or {}), 1)) .. "\n   " .. who(r.who) .. verb .. muted("  " .. (r.z or "") .. ", " .. UI.ago(r.t))
  end
  local function streakLine(label, c)
    if not c then return label .. muted("none yet") end
    return label .. "|cfffcd34d" .. c.n .. "|r by " .. who(c.r.who) .. muted("  " .. UI.ago(c.r.t))
  end

  page.refresh = function()
    local h = Core.highlights()
    if h.firstBlood then
      local r = h.firstBlood
      fb.body:SetText(who(r.who) .. " drew first blood on " .. Announce.foeText(r)
        .. muted("  ·  " .. date("%H:%M", r.t) .. (r.z and ("  ·  " .. r.z) or "")))
    else
      fb.body:SetText(muted("No kill today yet. The first kill in your friend group today is first blood."))
    end

    local lines = top(h.streaks, function(i, x)
      local call = Announce.streakText({ st = x.n, mk = 1 }):match("%((.-)%)")
      return i .. ". " .. who(x.who) .. "  |cfffcd34d" .. x.n .. "|r" .. (call and muted("  " .. call) or "")
    end)
    boxes.streaks.body:SetText(#lines > 0 and table.concat(lines, "\n") or muted("Nobody is on a streak right now."))

    boxes.rumble.body:SetText(rumbleLine("Today: ", h.rumbleToday) .. "\n" .. rumbleLine("All time: ", h.rumbleAll))

    lines = top(h.killers, function(i, x) return i .. ". " .. who(x.who) .. "  |cff34d399" .. x.n .. "|r kills" end)
    boxes.killers.body:SetText(#lines > 0 and table.concat(lines, "\n") or muted("No kills today yet."))

    boxes.longest.body:SetText(streakLine("Today: ", h.streakToday) .. "\n" .. streakLine("All time: ", h.streakAll)
      .. "\n" .. (h.multiAll and ("Best multi-kill: |cfffcd34d" .. h.multiAll.n .. "|r by " .. who(h.multiAll.r.who))
      or muted("Best multi-kill: none yet")))

    lines = top(h.hunted, function(i, x)
      return i .. ". " .. Announce.classColored(x.name, x.c) .. "  " .. muted("killed " .. x.n .. "x") end)
    boxes.hunted.body:SetText(#lines > 0 and table.concat(lines, "\n") or muted("No kills yet."))

    lines = top(h.nemesis, function(i, x)
      return i .. ". " .. Announce.classColored(x.name, x.c) .. "  " .. muted("killed us " .. x.n .. "x") end)
    boxes.nemesis.body:SetText(#lines > 0 and table.concat(lines, "\n") or muted("Nobody has killed us. Yet."))

    lines = {}
    for _, r in ipairs(Core.manualLog(manualLines)) do lines[#lines + 1] = UI.manualText(r) end
    boxes.manual.body:SetText(#lines > 0 and table.concat(lines, "\n")
      or muted("No manual changes. Kills, deaths and assists added or removed by hand show up here for everyone."))
  end
end

-- "Kara Stone added a kill on Grim Tusk by hand  ·  12 min ago" / "... removed a death (Velka Ashborn)"
local KIND_WORD = { K = "kill", D = "death", A = "assist" }
function UI.manualText(r)
  local who = Announce.classColored(r.who, (DSDDB.chars[r.who] or {}).class)
  local foe = Announce.classColored(r.foe or "?", r.fc)
  local when = "|cff94a3b8  ·  " .. UI.ago(r.t) .. "|r"
  if r.kind == "X" then
    local target = DSDDB.records[r.ref or ""]
    local kind = KIND_WORD[r.refKind or (target and target.kind) or ""] or "record"
    local of = target and target.t and (", from " .. UI.ago(target.t)) or ""
    return who .. " |cfff87171removed|r a " .. kind .. " (" .. foe .. of .. ")" .. when
  end
  local verb = r.kind == "K" and " on " or r.kind == "A" and " on " or " to "
  return who .. " |cff34d399added|r a " .. (KIND_WORD[r.kind] or "record") .. verb .. foe .. when
end

-- the manual entry panel (Settings > Manual entry): add a missed kill / death / assist, or remove one of yours
function UI.buildManual()
  local template = BackdropTemplateMixin and "BackdropTemplate" or nil
  local p = Style.panel("Frame", "DSDManual", ui.frame, "app", template)
  p:SetSize(460, 380)
  p:SetPoint("TOP", ui.frame, "TOP", 0, -60)
  p:SetFrameLevel(ui.frame:GetFrameLevel() + 40)
  p:EnableMouse(true)
  p:Hide()
  ui.manual = p
  local t = Style.text(p, 14, "amberText")
  t:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -16)
  t:SetText("Manual entry")
  local close = UI.button(p, 24, 22, nil, "dangerHover")
  close:SetLabel("X")
  close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -14, -14)
  close:SetScript("OnClick", function() p:Hide() end)
  local s = Style.text(p, 10, "textMuted")
  s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -4)
  s:SetPoint("RIGHT", p, "RIGHT", -16, 0)
  s:SetJustifyH("LEFT")
  s:SetText("For a kill, death or assist DSD missed, or one it got wrong. Everything you add or remove here is "
    .. "marked as manual and shown to all your friends in Highlights. You can only change your own records.")

  local kind = "K"
  local kinds = UI.tabBar(p, { { key = "Kill", value = "K" }, { key = "Death", value = "D" },
    { key = "Assist", value = "A" } }, 80, 22, function(v) kind = v end)
  kinds:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -74)
  kinds:Select("K")
  local eb = Style.panel("EditBox", nil, p, "track")
  eb.noOpacity = true
  Style.applyPanel(eb)
  eb:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -104)
  eb:SetSize(300, 24)
  eb:SetAutoFocus(false)
  eb:SetMaxLetters(48)
  eb:SetTextInsets(6, 6, 0, 0)
  eb:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "")
  eb:SetTextColor(1, 1, 1, 1)
  local add = UI.button(p, 110, 24, "Add", "emerald")
  add:SetPoint("LEFT", eb, "RIGHT", 8, 0)
  local hint = Style.text(p, 10, "textMuted")
  hint:SetPoint("TOPLEFT", eb, "BOTTOMLEFT", 0, -4)
  hint:SetText("Enemy player (First Last). Target them and the name, class and level are filled in.")
  local msg = Style.text(p, 10, "amberText")
  msg:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -4)
  msg:SetPoint("RIGHT", p, "RIGHT", -16, 0)
  msg:SetJustifyH("LEFT")

  local cap = UI.label(p, "YOUR RECENT RECORDS", 10, "amberText")
  cap:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -178)
  local rows = {}
  for i = 1, 7 do
    local row = CreateFrame("Frame", nil, p)
    row:SetSize(428, 22)
    row:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -194 - (i - 1) * 24)
    row.text = Style.text(row, 11, "textPri")
    row.text:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.text:SetWidth(330)
    row.text:SetJustifyH("LEFT")
    if row.text.SetWordWrap then row.text:SetWordWrap(false) end
    row.remove = UI.button(row, 86, 20, "Remove", "dangerHover")
    row.remove:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    row.remove:SetScript("OnClick", function(self)
      local r = row.item
      if not r then return end
      local now = GetTime()
      if self.armedAt and now - self.armedAt < 4 then
        self.armedAt = nil
        self:SetLabel("Remove")
        local ok, why = Core.removeManual(r.id)
        msg:SetText(ok and ("Removed. Your friends see it in Highlights.") or why)
        p.refresh()
      else
        self.armedAt = now
        self:SetLabel("Sure?")
      end
    end)
    rows[i] = row
  end

  local target = {}
  local function doAdd()
    local name = eb:GetText()
    local same = target.name and Core.short(name) and Core.short(name):lower() == target.name:lower()
    local rec, why = Core.addManual(kind, name, same and target.class or nil, same and target.level or nil)
    if rec then
      msg:SetText("Added: " .. UI.manualText(rec))
      eb:SetText("")
      eb:ClearFocus()
      p.refresh()
    else
      msg:SetText(why)
    end
  end
  add:SetScript("OnClick", doAdd)
  eb:SetScript("OnEnterPressed", doAdd)
  eb:SetScript("OnEscapePressed", function() eb:ClearFocus() end)
  p:SetScript("OnHide", function() eb:ClearFocus() end)

  function p.refresh()
    local me = Core.me()
    local mine = Core.records(function(r) return r.who == me end)
    for i, row in ipairs(rows) do
      local r = mine[i]
      row.item = r
      if r then
        row.text:SetText((KIND[r.kind] or r.kind) .. (r.man and "*" or "") .. "  " .. Announce.classColored(r.foe or "?", r.fc)
          .. "|cff94a3b8  ·  " .. UI.ago(r.t) .. (r.z and ("  ·  " .. r.z) or "") .. "|r")
        row.remove.armedAt = nil
        row.remove:SetLabel("Remove")
        row:Show()
      else
        row:Hide()
      end
    end
  end
  function p.open()
    target = {}
    local name = Core.unitName("target")
    if name and Core.call(UnitIsPlayer, "target") and Core.call(UnitIsEnemy, "player", "target") then
      local _, classFile = Core.call(UnitClass, "target")
      target = { name = name, class = Core.Str(classFile), level = Core.Num(Core.call(UnitLevel, "target")) }
    end
    eb:SetText(target.name or "")
    msg:SetText("")
    p.refresh()
    p:Show()
  end
end

-- profile sheet of one character (the person icon on the dashboard)
function UI.buildProfile()
  local template = BackdropTemplateMixin and "BackdropTemplate" or nil
  local p = Style.panel("Frame", "DSDProfile", ui.frame, "app", template)
  p:SetSize(560, 410)
  p:SetPoint("TOP", ui.frame, "TOP", 0, -60)
  p:SetFrameLevel(ui.frame:GetFrameLevel() + 40)
  p:EnableMouse(true)
  p:Hide()
  ui.profile = p
  local title = Style.text(p, 16, "amberText")
  title:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -16)
  local sub = Style.text(p, 10.5, "textMuted")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
  local close = UI.button(p, 24, 22, nil, "dangerHover")
  close:SetLabel("X")
  close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -14, -14)
  close:SetScript("OnClick", function() p:Hide() end)

  local function block(caption, color, x, y, w, h)
    local b = Style.panel("Frame", nil, p, "card")
    b:SetPoint("TOPLEFT", p, "TOPLEFT", x, y)
    b:SetSize(w, h)
    b.cap = UI.label(b, caption, 9.5, color)
    b.cap:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -8)
    b.body = Style.text(b, 11, "textPri")
    b.body:SetPoint("TOPLEFT", b.cap, "BOTTOMLEFT", 0, -6)
    b.body:SetPoint("RIGHT", b, "RIGHT", -10, 0)
    b.body:SetJustifyH("LEFT")
    b.body:SetJustifyV("TOP")
    if b.body.SetSpacing then b.body:SetSpacing(2) end
    return b
  end
  local W = 260
  local stats = block("RECORD", "amberText", 16, -62, W * 2 + 8, 50)
  local killed = block("KILLED MOST", "emeraldTxt", 16, -120, W, 112)
  local killedBy = block("KILLED BY MOST", "redText", 16 + W + 8, -120, W, 112)
  local classes = block("CLASSES", "amberText", 16, -240, W, 92)
  local levels = block("LEVELS AND PLACES", "amberText", 16 + W + 8, -240, W, 92)
  local recent = block("LAST FIGHTS", "textMuted", 16, -340, W * 2 + 8, 56)

  local function muted(t) return "|cff94a3b8" .. t .. "|r" end
  local function list(t, fmt, n)
    local out = {}
    for i = 1, math.min(n or 5, #t) do out[#out + 1] = fmt(i, t[i]) end
    return #out > 0 and table.concat(out, "\n") or muted("nobody yet")
  end

  function p.show(name)
    local pr = Core.profile(name)
    local ch = DSDDB.chars[name] or {}
    title:SetText(Announce.classColored(name, ch.class))
    local bits = {}
    if ch.level then bits[#bits + 1] = "Level " .. ch.level end
    if ch.class then bits[#bits + 1] = className(ch.class) end
    if ch.guild then bits[#bits + 1] = "<" .. ch.guild .. ">" end
    if name == Core.me() then bits[#bits + 1] = "you" elseif ch.mine then bits[#bits + 1] = "your alt" end
    sub:SetText(table.concat(bits, "  ·  "))
    stats.body:SetText(string.format("Kills |cff34d399%d|r   Deaths |cfff87171%d|r   Assists |cfffcd34d%d|r   KDA %s   "
      .. "Best streak %d   Rumbles %d   First bloods %d", pr.k, pr.d, pr.a, ratio(pr), pr.best, pr.rumbles, pr.firstBloods))
    killed.body:SetText(list(pr.killed, function(i, x)
      return i .. ". " .. Announce.classColored(x.name, x.c) .. "  " .. muted(x.n .. "x") end))
    killedBy.body:SetText(list(pr.killedBy, function(i, x)
      return i .. ". " .. Announce.classColored(x.name, x.c) .. "  " .. muted(x.n .. "x") end))
    local ck, cd = pr.classKilled[1], pr.classKilledBy[1]
    classes.body:SetText(
      "Killed most: " .. (ck and (Announce.classColored(className(ck.name), ck.name) .. muted("  " .. ck.n .. "x")) or muted("none yet"))
      .. "\nKilled by most: " .. (cd and (Announce.classColored(className(cd.name), cd.name) .. muted("  " .. cd.n .. "x")) or muted("none yet"))
      .. "\n" .. muted(#pr.classKilled .. " classes killed, killed by " .. #pr.classKilledBy))
    levels.body:SetText(
      "Avg. level of players killed: " .. (pr.avgKillLevel and string.format("|cfffcd34d%.1f|r", pr.avgKillLevel) or muted("--"))
      .. "\nAvg. level of their killers: " .. (pr.avgDeathLevel and string.format("|cfffcd34d%.1f|r", pr.avgDeathLevel) or muted("--"))
      .. "\nMost kills in: " .. (pr.zones[1] and (pr.zones[1].name .. muted("  " .. pr.zones[1].n .. "x")) or muted("--")))
    local lines = {}
    for i = 1, math.min(2, #pr.recent) do
      local r = pr.recent[i]
      lines[#lines + 1] = (KIND[r.kind] or r.kind) .. "  " .. Announce.classColored(r.foe or "?", r.fc)
        .. muted("  ·  " .. UI.ago(r.t) .. (r.z and ("  ·  " .. r.z) or ""))
    end
    recent.body:SetText(#lines > 0 and table.concat(lines, "\n") or muted("No fights yet."))
    p.name = name
    p:Show()
  end
end

function UI.openProfile(name)
  UI.show(true)
  if ui.manual then ui.manual:Hide() end
  ui.profile.show(name)
end

function UI.openManual()
  UI.show(true)
  if DSD.Demo and DSD.Demo.on then UI.say("Demo mode is on: switch it off first.") return end
  ui.manual.open()
end

----------------------------------------------------------------------------------------------------
-- Friends
----------------------------------------------------------------------------------------------------

-- does a fight match the search text? Every word must appear somewhere in the fight.
function UI.fightMatches(r, text)
  local hay = { r.who or "", r.foe or "", r.z or "", r.sub or "", r.by or "", KIND[r.kind] or "",
    r.fc and className(r.fc) or "", r.fc or "", r.man and "manual" or "", r.rumble and "rumble" or "1v1" }
  for _, n in ipairs(r.allies or {}) do hay[#hay + 1] = n end
  for _, n in ipairs(r.enemies or {}) do hay[#hay + 1] = n end
  for n, x in pairs(r.info or {}) do if x.c then hay[#hay + 1] = className(x.c) end end
  local all = table.concat(hay, " "):lower()
  for word in text:gmatch("%S+") do
    if not all:find(word, 1, true) then return false end
  end
  return true
end

function UI.buildFriends()
  local page = newPage("friends")
  local p = page.frame

  local intro = Style.text(p, 11, "textSec")
  intro:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
  intro:SetPoint("RIGHT", p, "RIGHT", -230, 0)
  intro:SetJustifyH("LEFT")
  intro:SetText("Friends' characters that run DSD. Kills are shared by hidden addon whispers, only between the "
    .. "characters on this list, so no guild is needed. Same faction only. When you log in, DSD fetches "
    .. "everything you missed from whoever is online.")

  local add = UI.button(p, 110, 24, "+ Add Friend", "emerald")
  add:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
  add:SetScript("OnClick", function() UI.openAddFriend() end)
  local sync = UI.button(p, 100, 24, "Sync now", "slate")
  sync:SetPoint("RIGHT", add, "LEFT", -6, 0)
  sync:SetScript("OnClick", function()
    if DSD.Sync then DSD.Sync.forceAll() end
    UI.say("Asking your friends for their kills and stats.")
  end)

  local function records(it)
    local n = 0
    for _, r in pairs(DSDDB.records) do if r.who == it.name then n = n + 1 end end
    return n
  end
  local function ch(it) return DSDDB.chars[it.name] or {} end
  local COLS = { { w = 200, key = "Character", sort = function(it) return it.name end },
    { w = 100, key = "Status", sort = function(it) return it.online and 2 or it.lastSeen and 1 or 0 end },
    { w = 110, key = "Last seen", sort = function(it) return it.lastSeen end },
    { w = 50, key = "Lv", justify = "CENTER", sort = function(it) return ch(it).level end },
    { w = 80, key = "Records", justify = "CENTER", sort = records },
    { w = 70, key = "DSD", justify = "CENTER", sort = function(it) return ch(it).ver end } }
  local lst
  lst = UI.list(p, 40, 24, COLS, {
    header = true,
    onRowCreated = function(row)
      row.remove = UI.button(row, 70, 18, "Remove", "dangerHover")
      row.remove:SetPoint("RIGHT", row, "RIGHT", -4, 0)
      row.remove:SetScript("OnClick", function(self)
        local it = row.item
        if not it then return end
        local now = GetTime()
        if self.armedAt and now - self.armedAt < 4 then
          self.armedAt = nil
          self:SetLabel("Remove")
          local ok, why = Core.removeFriend(it.name)
          UI.say(ok and (it.name .. " removed from your friends. Their records stay.") or why)
          UI.refresh()
        else
          self.armedAt = now
          self:SetLabel("Sure?")
        end
      end)
    end,
    render = function(row, it)
      local c = row.cells
      local ch = DSDDB.chars[it.name] or {}
      c[1]:SetText(Announce.classColored(it.name, ch.class))
      if it.online then c[2]:SetText("|cff34d399online|r")
      elseif it.lastSeen then c[2]:SetText("|cff94a3b8offline|r")
      else c[2]:SetText("|cff64748bwaiting|r") end
      c[3]:SetText(it.lastSeen and UI.ago(it.lastSeen) or "never")
      c[4]:SetText(ch.level or "--")
      local n = 0
      for _, r in pairs(DSDDB.records) do if r.who == it.name then n = n + 1 end end
      c[5]:SetText(n)
      c[6]:SetText(ch.ver or "--")
      row.remove.armedAt = nil
      row.remove:SetLabel("Remove")
    end,
  })
  lst:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -56)
  lst:SetPoint("RIGHT", p, "RIGHT", 0, 0)
  lst:SetVisibleRows(14)
  page.layout = function(w, h) lst:SetVisibleRows(14 + math.floor((h - UI.PAGE_H) / 24)) end
  lst:SetEmptyText("Nobody yet. Click \"+ Add Friend\" and type a character name (First Last).")

  page.refresh = function() lst:SetData(Core.friendList(), true) end
end

----------------------------------------------------------------------------------------------------
-- Add Friend box
----------------------------------------------------------------------------------------------------

function UI.buildAddFriend()
  local template = BackdropTemplateMixin and "BackdropTemplate" or nil
  local p = Style.panel("Frame", "DSDAddFriend", ui.frame, "app", template)
  p:SetSize(380, 140)
  p:SetPoint("TOP", ui.frame, "TOP", 0, -80)
  p:SetFrameLevel(ui.frame:GetFrameLevel() + 40)
  p:EnableMouse(true)
  p:Hide()
  ui.addBox = p
  local t = Style.text(p, 14, "amberText")
  t:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -16)
  t:SetText("Add Friend")
  local s = Style.text(p, 10, "textMuted")
  s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -4)
  s:SetPoint("RIGHT", p, "RIGHT", -16, 0)
  s:SetJustifyH("LEFT")
  s:SetText("Character name as shown in game (First Last). Target them and the name is filled in.")
  local eb = Style.panel("EditBox", nil, p, "track")
  eb.noOpacity = true
  Style.applyPanel(eb)
  eb:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -64)
  eb:SetPoint("TOPRIGHT", p, "TOPRIGHT", -16, -64)
  eb:SetHeight(24)
  eb:SetAutoFocus(false)
  eb:SetMaxLetters(48)
  eb:SetTextInsets(6, 6, 0, 0)
  eb:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "")
  eb:SetTextColor(1, 1, 1, 1)
  local ok = UI.button(p, 90, 22, "Add", "emerald")
  ok:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 16, 14)
  local cancel = UI.button(p, 80, 22, "Cancel", "slate")
  cancel:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -16, 14)
  local msg = Style.text(p, 10, "redText")
  msg:SetPoint("LEFT", ok, "RIGHT", 10, 0)
  msg:SetPoint("RIGHT", cancel, "LEFT", -8, 0)
  msg:SetJustifyH("LEFT")
  local function doAdd()
    local good, text = Core.addFriend(eb:GetText())
    if good then
      UI.say(text)
      p:Hide()
      UI.refresh()
    else
      msg:SetText(text)
    end
  end
  ok:SetScript("OnClick", doAdd)
  eb:SetScript("OnEnterPressed", doAdd)
  eb:SetScript("OnEscapePressed", function() p:Hide() end)
  cancel:SetScript("OnClick", function() p:Hide() end)
  p:SetScript("OnHide", function() eb:ClearFocus() end)
  p.edit, p.msg = eb, msg
end

function UI.openAddFriend()
  UI.show(true)
  local p = ui.addBox
  local target = Core.unitName("target")
  local friendly = target and Core.call(UnitIsPlayer, "target") and not Core.call(UnitIsEnemy, "player", "target")
  p.edit:SetText(friendly and target or "")
  p.msg:SetText("")
  p:Show()
  p.edit:SetFocus()
  p.edit:HighlightText()
end

----------------------------------------------------------------------------------------------------
-- Settings
----------------------------------------------------------------------------------------------------

function UI.applySettings()
  local s = Core.S()
  Style.setSkin(s.skin)
  Style.applyBackgroundOpacity(s.bgOpacity or 100)
  UI.applyMinimap()
end

function UI.buildSettings()
  local page = newPage("settings")
  local p = page.frame
  local s = function() return Core.S() end
  local col1 = CreateFrame("Frame", nil, p)
  col1:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
  col1:SetSize(360, 440)
  local col2 = CreateFrame("Frame", nil, p)
  col2:SetPoint("TOPLEFT", p, "TOPLEFT", 386, 0)
  col2:SetSize(350, 440)

  local function section(parent, key, y)
    local fs = UI.label(parent, key, 10, "amberText")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    return fs
  end
  local widgets = {}

  -- LOOK
  section(col1, "LOOK", 0)
  widgets.skin = UI.tabBar(col1, { { key = "Modern", value = "modern" }, { key = "Blizzard", value = "classic" },
    { key = "Grudge", value = "grudge" } }, 110, 22, function(v)
      s().skin = v
      UI.applySettings()
    end)
  widgets.skin:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -16)
  widgets.opacity = UI.slider(col1, 340, "Background opacity", 30, 100, 5, function(v) return v .. "%" end,
    function(v) s().bgOpacity = v Style.applyBackgroundOpacity(v) end)
  widgets.opacity:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -48)

  -- POPUPS
  section(col1, "KILL POPUPS", -100)
  widgets.popups = UI.checkbox(col1, "Show kill popups", function(v) s().popups = v end)
  widgets.popups:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -116)
  widgets.pstyle = UI.tabBar(col1, { { key = "Fire", value = "fire" }, { key = "Modern", value = "modern" },
    { key = "Blizzard", value = "classic" } }, 110, 22, function(v) s().popupStyle = v end)
  widgets.pstyle:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -138)
  widgets.pscale = UI.slider(col1, 340, "Popup size", 50, 150, 10, function(v) return v .. "%" end,
    function(v) s().popupScale = v Announce.place() end)
  widgets.pscale:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -170)
  widgets.pdur = UI.slider(col1, 340, "Popup duration (how long a popup stays on screen)", 15, 100, 5,
    function(v) return string.format("%.1f s", v / 10) end, function(v) s().popupDuration = v / 10 end)
  widgets.pdur:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -214)
  local testKill = UI.button(col1, 110, 22, "Test next kill", "amber")
  testKill:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -258)
  testKill:SetTooltip("Each click is the next kill of a pretend streak: first blood, double kill, ... Click fast for multi-kills.")
  testKill:SetScript("OnClick", function() Announce.testNext() end)
  local testReset = UI.button(col1, 70, 22, "Restart", "slate")
  testReset:SetPoint("LEFT", testKill, "RIGHT", 6, 0)
  testReset:SetScript("OnClick", function() Announce.testReset() end)
  local move = UI.button(col1, 140, 22, "Move popup", "slate")
  move:SetPoint("LEFT", testReset, "RIGHT", 6, 0)
  move:SetScript("OnClick", function()
    if Announce.moving then
      Announce.lock() move:SetLabel("Move popup")
    else
      Announce.unlock() move:SetLabel("Lock popup")
    end
  end)

  -- FIGHTS
  section(col1, "MULTI-KILLS", -294)
  widgets.window = UI.slider(col1, 340, "Multi-kill window (seconds between kills)", 8, 30, 1,
    function(v) return v .. " s" end, function(v) s().multiWindow = v end)
  widgets.window:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -310)
  local note = Style.text(col1, 10, "textMuted")
  note:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -354)
  note:SetWidth(340)
  note:SetJustifyH("LEFT")
  local manual = UI.button(col1, 200, 22, "Add or remove a kill by hand", "slate")
  manual:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -404)
  manual:SetTooltip("For a kill, death or assist DSD missed. Manual changes are marked and shown to all your friends in Highlights.")
  manual:SetScript("OnClick", function() UI.openManual() end)
  note:SetText("First blood: the first kill of the day in your friend group. Streaks: kills without dying, 3 to 10 in "
    .. "order, then a random streak call for every kill after 10. Any death ends the streak.")

  -- AUDIO
  section(col2, "AUDIO", 0)
  widgets.sound = UI.checkbox(col2, "Sounds on", function(v) s().sound = v end)
  widgets.sound:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -16)
  widgets.sound:SetWidth(120)
  widgets.voiceMode = UI.tabBar(col2, { { key = "Voice lines", value = "voices" }, { key = "WoW sounds", value = "wow" } },
    100, 20, function(v) s().voiceMode = v end)
  widgets.voiceMode:SetPoint("TOPLEFT", col2, "TOPLEFT", 126, -14)
  widgets.voiceMode.buttons[2]:SetTooltip("No voice lines: the game's own sounds instead (raid warning horn for first blood, "
    .. "battleground fanfare for multi-kills, level-up chime for streaks, quest complete for kills, alarm for a friend's "
    .. "death, ready check for your own death).")
  widgets.volume = UI.slider(col2, 330, "Volume", 0, 100, 25, function(v) return v == 0 and "off" or (v .. "%") end,
    function(v) s().volume = v end)
  widgets.volume:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -40)
  local chCap = UI.label(col2, "Sound channel (follows the game's volume slider for it)", 10, "textSec")
  chCap:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -82)
  widgets.channel = UI.tabBar(col2, { { key = "Master", value = "Master" }, { key = "Effects", value = "SFX" },
    { key = "Dialog", value = "Dialog" } }, 104, 20, function(v) s().channel = v end)
  widgets.channel:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -98)
  widgets.custom = UI.checkbox(col2, "Use my own sound files (Media\\Custom)", function(v) s().customSounds = v end)
  widgets.custom:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -126)
  widgets.custom.label:SetWidth(320)
  local dcCap = UI.label(col2, "Death calls", 11, "textSec")
  dcCap:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -148)
  widgets.deathCalls = UI.tabBar(col2, { { key = "Off", value = "off" }, { key = "Male", value = "male" },
    { key = "Female", value = "female" }, { key = "Mixed", value = "mixed" } }, 58, 18, function(v) s().deathCalls = v end)
  widgets.deathCalls:SetPoint("TOPLEFT", col2, "TOPLEFT", 82, -146)
  local testAll = UI.button(col2, 130, 22, "Play all sounds", "slate")
  testAll:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -168)
  local testDeath = UI.button(col2, 110, 22, "Test death", "slate")
  testDeath:SetPoint("LEFT", testAll, "RIGHT", 6, 0)
  testDeath:SetScript("OnClick", function()
    Announce.death({ foe = "Grimtusk Bloodaxe", fc = "WARRIOR", fl = 34 })
  end)
  testAll:SetScript("OnClick", function() Announce.testAll() end)

  -- TRACKING
  section(col2, "TRACK", -198)
  local checks = {
    { "trackKills", "My kills" }, { "trackAssists", "My assists" }, { "trackDeaths", "My deaths to enemy players" },
    { "friendPopups", "Popups for friends' kills and deaths" }, { "friendSounds", "\"An ally / enemy has been slain\" sounds" },
    { "friendAnnouncer", "Friends' kills play their announcer calls" },
    { "sync", "Share with friends (addon whispers)" }, { "minimap", "Minimap button" },
  }
  for i, c in ipairs(checks) do
    local cb = UI.checkbox(col2, c[2], function(v)
      s()[c[1]] = v
      if c[1] == "minimap" then UI.applyMinimap() end
    end)
    cb:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -214 - (i - 1) * 20)
    widgets[c[1]] = cb
  end
  local reset = UI.button(col2, 170, 22, "Delete all records", "dangerHover")
  reset:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -380)
  reset:SetScript("OnClick", function(self)
    local now = GetTime()
    if DSD.Demo and DSD.Demo.on then UI.say("Demo mode is on: switch it off first.") return end
    if self.armedAt and now - self.armedAt < 4 then
      self.armedAt = nil
      self:SetLabel("Delete all records")
      wipe(DSDDB.records) wipe(DSDDB.best)
      UI.say("All records deleted on this computer (friends keep theirs).")
      UI.refresh()
    else
      self.armedAt = now
      self:SetLabel("Sure? Click again")
    end
  end)
  -- demo mode: tiny, next to the delete button
  widgets.demo = UI.checkbox(col2, "Demo mode", function(v)
    DSD.Demo.set(v)
    UI.say(v and "Demo mode on: made-up friends and fights, for a look at DSD populated. Your real data is untouched, "
      .. "still tracked and shared. Off again here, with /dsd demo, or at your next login."
      or "Demo mode off: your real data is back.")
  end)
  widgets.demo:SetSize(110, 16)
  widgets.demo.label:SetTextColor(0.55, 0.6, 0.68)
  widgets.demo:SetPoint("LEFT", reset, "RIGHT", 16, 0)
  local credit = Style.text(col2, 9, "textMuted")
  credit:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -408)
  credit:SetWidth(340)
  credit:SetJustifyH("LEFT")
  credit:SetText("Popup effects and effect sounds: Grudgekeeper by vebjorn (MIT). Voice lines by the author. "
    .. "See README for your own sound files.")

  page.refresh = function()
    local st = Core.S()
    widgets.skin:Select(st.skin)
    widgets.opacity:SetValueQuiet(st.bgOpacity or 100)
    widgets.popups:SetChecked(st.popups)
    widgets.pstyle:Select(st.popupStyle)
    widgets.pscale:SetValueQuiet(st.popupScale or 100)
    widgets.pdur:SetValueQuiet(math.floor((st.popupDuration or 2.5) * 10 + 0.5))
    widgets.window:SetValueQuiet(st.multiWindow or 18)
    widgets.sound:SetChecked(st.sound)
    widgets.voiceMode:Select(st.voiceMode or "voices")
    widgets.volume:SetValueQuiet(st.volume or 100)
    widgets.channel:Select(st.channel or "Master")
    widgets.custom:SetChecked(st.customSounds)
    widgets.deathCalls:Select(st.deathCalls or "mixed")
    widgets.demo:SetChecked(DSD.Demo.on)
    for _, c in ipairs(checks) do widgets[c[1]]:SetChecked(st[c[1]]) end
  end
end

----------------------------------------------------------------------------------------------------
-- Minimap button (no library needed; same as DWD's)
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
    if button == "RightButton" then
      UI.show(true)
      UI.selectTab("settings")
    else
      UI.show()
    end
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
    GameTooltip:SetText("DSD — " .. DSD.TAGLINE, 1, 0.82, 0)
    local s = Core.kda()[Core.me()] or { k = 0, d = 0, a = 0 }
    GameTooltip:AddLine(string.format("K %d  D %d  A %d  ·  streak %d", s.k, s.d, s.a, Core.myStreak()), 1, 1, 1)
    GameTooltip:AddLine("Left-click: dashboard", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Right-click: settings", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Drag: move the button", 0.6, 0.6, 0.6)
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
