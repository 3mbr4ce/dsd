-- DSD: Deal Some Death - the window: Dashboard | Fights | Friends | Settings, the Add Friend box, minimap button
-- Built from the DWD / AWA widgets (DSD_Widgets.lua) and looks (DSD_Style.lua) so it feels like the same suite.
local ADDON, DSD = ...
local Core, Style, UI, Announce = DSD.Core, DSD.Style, DSD.UI, DSD.Announce
local L = DSD.L

local ui = {}
UI.ui = ui
UI.MEDIA = "Interface\\AddOns\\DSD\\Media\\"
UI.W, UI.H = 780, 540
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
  f:SetSize(UI.W, UI.H)
  f:SetFrameStrata("DIALOG")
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
    { key = "Friends", value = "friends" },
    { key = "Settings", value = "settings" },
  }, 120, 24, function(v) UI.selectTab(v) end)
  ui.tabs:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 8, -8)

  ui.content = Style.panel("Frame", nil, f, "well")
  layout()

  UI.buildDashboard()
  UI.buildFights()
  UI.buildFriends()
  UI.buildSettings()
  UI.buildAddFriend()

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
  return UI.pages[name]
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

  local cap = UI.label(p, "CHARACTERS", 10, "textMuted")
  cap:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -68)
  local sync = UI.button(p, 90, 20, "Sync now", "slate")
  sync:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -64)
  sync:SetScript("OnClick", function()
    if DSD.Sync then DSD.Sync.forceAll() end
    UI.say("Asking your friends for their kills and stats.")
  end)

  local COLS = { { w = 176, key = "Character" }, { w = 38, key = "Lv", justify = "CENTER" },
    { w = 62, key = "XP", justify = "CENTER" }, { w = 84, key = "Class" }, { w = 40, key = "K", justify = "CENTER" },
    { w = 40, key = "D", justify = "CENTER" }, { w = 40, key = "A", justify = "CENTER" },
    { w = 50, key = "KDA", justify = "CENTER" }, { w = 44, key = "Best", justify = "CENTER" },
    { w = 52, key = "iLvl", justify = "CENTER" }, { w = 96, key = "Status" } }
  local lst = UI.list(p, 11, 21, COLS, {
    header = true,
    render = function(row, it)
      local c = row.cells
      c[1]:SetText(Announce.classColored(it.name, it.c.class) .. (it.me and "  |cff94a3b8(you)|r" or ""))
      c[2]:SetText(it.c.level or "--")
      c[3]:SetText((it.c.xp and it.c.xpMax and it.c.xpMax > 0) and string.format("%d%%", it.c.xp / it.c.xpMax * 100) or "--")
      c[4]:SetText(className(it.c.class))
      c[5]:SetText(it.s.k) c[6]:SetText(it.s.d) c[7]:SetText(it.s.a)
      c[8]:SetText(ratio(it.s))
      c[9]:SetText(DSDDB.best[it.name] or 0)
      c[10]:SetText(it.c.ilvl or "--")
      if it.me then c[11]:SetText("|cff34d399online|r")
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
    local kda = Core.kda()
    local me = Core.me()
    local mine = kda[me] or { k = 0, d = 0, a = 0, rumbles = 0 }
    cards[1].val:SetText(mine.k)
    cards[2].val:SetText(mine.d)
    cards[3].val:SetText(mine.a)
    cards[4].val:SetText(ratio(mine))
    cards[5].val:SetText((Core.run.streak or 0) .. " / " .. (DSDDB.best[me] or 0))
    cards[6].val:SetText(mine.rumbles)
    local zero = { k = 0, d = 0, a = 0, rumbles = 0 }
    local data = { { name = me, me = true, c = DSDDB.chars[me] or {}, s = kda[me] or zero } }
    local friends = Core.friendList()
    for _, fr in ipairs(friends) do
      data[#data + 1] = { name = fr.name, f = fr, c = DSDDB.chars[fr.name] or {}, s = kda[fr.name] or zero }
    end
    lst:SetData(data, true)
    if #friends == 0 then empty:Show() else empty:Hide() end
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

  local COLS = { { w = 72, key = "When" }, { w = 112, key = "Who" }, { w = 54, key = "Event" },
    { w = 126, key = "Enemy" }, { w = 60, key = "Fight", justify = "CENTER" } }
  local lst = UI.list(p, 16, 21, COLS, {
    header = true,
    render = function(row, r)
      local c = row.cells
      c[1]:SetText(UI.ago(r.t))
      c[2]:SetText(r.who or "?")
      c[3]:SetText(KIND[r.kind] or r.kind)
      Style.setColor(c[3], KIND_COLOR[r.kind] or "textPri")
      c[4]:SetText(Announce.classColored(r.foe or "?", r.fc))
      c[5]:SetText(r.rumble and string.format("|cfffcd34d%dv%d|r", 1 + #(r.allies or {}), #(r.enemies or {})) or "1v1")
      if r == selected then Style.setRole(row, "rowSel") else Style.setRole(row, (row.index % 2 == 0) and "rowEven" or "rowOdd") end
    end,
    onClick = function(r) selected = r UI.refresh() end,
  })
  lst:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -28)
  lst:SetWidth(440)
  lst:SetEmptyText("No world PvP yet. Kills, deaths and assists out in the world land here.")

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

  local function names(t, skipFirst)
    local out = {}
    for i, n in ipairs(t or {}) do if not (skipFirst and i == 1) then out[#out + 1] = n end end
    return #out > 0 and table.concat(out, ", ") or "none seen"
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
    if r.kind == "K" and r.st then
      lines[#lines + 1] = string.format("Streak: %d  ·  kills in a row: %d", r.st, r.mk or 1)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "|cff34d399On " .. r.who .. "'s side (fighting):|r"
    lines[#lines + 1] = r.who .. (#allies > 0 and (", " .. names(allies)) or "")
    lines[#lines + 1] = ""
    lines[#lines + 1] = "|cfff87171Enemies around:|r"
    lines[#lines + 1] = #enemies > 0 and names(enemies) or (r.foe or "?")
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
    local data = Core.records(function(r)
      if filter == "mine" then return r.who == me end
      if filter == "friends" then return r.who ~= me end
      if filter == "rumbles" then return r.rumble end
      return true
    end)
    lst:SetData(data, true)
    detail(selected)
  end
end

----------------------------------------------------------------------------------------------------
-- Friends
----------------------------------------------------------------------------------------------------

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

  local COLS = { { w = 200, key = "Character" }, { w = 100, key = "Status" }, { w = 110, key = "Last seen" },
    { w = 50, key = "Lv", justify = "CENTER" }, { w = 80, key = "Records", justify = "CENTER" },
    { w = 70, key = "DSD", justify = "CENTER" } }
  local lst
  lst = UI.list(p, 14, 24, COLS, {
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
          Core.removeFriend(it.name)
          UI.say(it.name .. " removed from your friends. Their records stay.")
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
  local testKill = UI.button(col1, 110, 22, "Test next kill", "amber")
  testKill:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -214)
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
  section(col1, "MULTI-KILLS", -252)
  widgets.window = UI.slider(col1, 340, "Multi-kill window (seconds between kills)", 8, 30, 1,
    function(v) return v .. " s" end, function(v) s().multiWindow = v end)
  widgets.window:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -268)
  local note = Style.text(col1, 10, "textMuted")
  note:SetPoint("TOPLEFT", col1, "TOPLEFT", 0, -312)
  note:SetWidth(340)
  note:SetJustifyH("LEFT")
  note:SetText("First blood: your first kill after logging in. Streaks: kills without dying, 3 to 10 in "
    .. "order, then a random streak call for every kill after 10. Any death ends the streak.")

  -- AUDIO
  section(col2, "AUDIO", 0)
  widgets.sound = UI.checkbox(col2, "Announcer voice and sounds", function(v) s().sound = v end)
  widgets.sound:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -16)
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
  local testAll = UI.button(col2, 130, 22, "Play all sounds", "slate")
  testAll:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -150)
  testAll:SetScript("OnClick", function() Announce.testAll() end)

  -- TRACKING
  section(col2, "TRACK", -190)
  local checks = {
    { "trackKills", "My kills" }, { "trackAssists", "My assists" }, { "trackDeaths", "My deaths to enemy players" },
    { "friendPopups", "Popups for friends' kills and deaths" }, { "friendSounds", "\"An ally / enemy has been slain\" sounds" },
    { "sync", "Share with friends (addon whispers)" }, { "minimap", "Minimap button" },
  }
  for i, c in ipairs(checks) do
    local cb = UI.checkbox(col2, c[2], function(v)
      s()[c[1]] = v
      if c[1] == "minimap" then UI.applyMinimap() end
    end)
    cb:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -206 - (i - 1) * 21)
    widgets[c[1]] = cb
  end
  local reset = UI.button(col2, 170, 22, "Delete all records", "dangerHover")
  reset:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -362)
  reset:SetScript("OnClick", function(self)
    local now = GetTime()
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
  local credit = Style.text(col2, 9, "textMuted")
  credit:SetPoint("TOPLEFT", col2, "TOPLEFT", 0, -396)
  credit:SetWidth(340)
  credit:SetJustifyH("LEFT")
  credit:SetText("Popup effects and effect sounds: Grudgekeeper by vebjorn (MIT). Voice lines are DSD's own "
    .. "placeholders. See README for your own sound files.")

  page.refresh = function()
    local st = Core.S()
    widgets.skin:Select(st.skin)
    widgets.opacity:SetValueQuiet(st.bgOpacity or 100)
    widgets.popups:SetChecked(st.popups)
    widgets.pstyle:Select(st.popupStyle)
    widgets.pscale:SetValueQuiet(st.popupScale or 100)
    widgets.window:SetValueQuiet(st.multiWindow or 18)
    widgets.sound:SetChecked(st.sound)
    widgets.volume:SetValueQuiet(st.volume or 100)
    widgets.channel:Select(st.channel or "Master")
    widgets.custom:SetChecked(st.customSounds)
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
    GameTooltip:AddLine(string.format("K %d  D %d  A %d  ·  streak %d", s.k, s.d, s.a, Core.run.streak or 0), 1, 1, 1)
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
