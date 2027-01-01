-- DSD: Deal Some Death - the Settings tab (4.0.0): a tree on the left (General, Kill calls, Popups, Map and points,
-- Data and help; "Show all settings" adds a page for every group of calls and for your own sound files), a search
-- box over it, and one page at a time on the right. Every row has a title, one dim line that says what it does,
-- and the control on the right. Changes are saved right away.
local ADDON, DSD = ...
local Core, T = DSD.Core, DSD.Theme
local L = function(...) return DSD.L(...) end

local Settings = {}
DSD.Settings = Settings

local TREE_W = 186

-- the pages, in tree order; kid = shown only with "Show all settings"
local PAGES = {
  { key = "general", name = "General", title = "General", desc = "Language, look and where DSD runs." },
  { key = "calls", name = "Kill calls", title = "Kill calls", desc = "What you hear and see when a fight ends." },
  { key = "fb", name = "First blood", kid = true, title = "Kill calls: First blood", desc = "The first kill of the day in your group." },
  { key = "multi", name = "Multi-kills", kid = true, title = "Kill calls: Multi-kills", desc = "Several kills shortly after each other." },
  { key = "streaks", name = "Streaks", kid = true, title = "Kill calls: Streaks", desc = "Kills in a row without dying." },
  { key = "miles", name = "Milestones", kid = true, title = "Kill calls: Milestones", desc = "Round numbers worth a cheer. The biggest one wins if several fit." },
  { key = "special", name = "Special kills and zones", kid = true, title = "Kill calls: Special kills and zones", desc = "Moments that do not happen every day." },
  { key = "deaths", name = "Deaths and fails", kid = true, title = "Kill calls: Deaths and fails", desc = "For the fights that did not go well." },
  { key = "fcalls", name = "Friends", kid = true, title = "Kill calls: Friends", desc = "What you hear when something happens to your friends." },
  { key = "own", name = "Own sound files", kid = true, title = "Kill calls: Own sound files", desc = "Use your own sounds instead of the DSD voice." },
  { key = "popups", name = "Popups", title = "Popups", desc = "The big text in the middle of your screen." },
  { key = "mapp", name = "Map and points", title = "Map and points", desc = "What the map shows first, and extra goals." },
  { key = "data", name = "Data and help", title = "Data and help", desc = "Your saved fights, version and links." },
  { key = "about", name = "About DSD", title = "About DSD", desc = "Who makes DSD, and the other addons of the suite." },
}
Settings.PAGES = PAGES
local BY = {}
for _, p in ipairs(PAGES) do BY[p.key] = p end

-- which settings each page resets ("Reset this page")
local RESET = {
  general = { "lang", "look", "uiScale", "minimap", "countBG" },
  calls = { "volume", "voiceSet", "deathCalls", "friendPopups", "friendSounds", "sound" },
  multi = { "multiWindow" },
  fcalls = { "friendAnnouncer" },
  popups = { "popups", "trophyPopups", "popupStyle", "popupScale", "popupDuration", "popupPos" },
  mapp = { "mapView", "mapColor", "challenges", "weekly", "bounty" },
}

local function S() return Core.S() end
local function changed()
  DSD.UI.applySettings()
end

----------------------------------------------------------------------------------------------------
-- Building blocks of a page
----------------------------------------------------------------------------------------------------

-- a page's content: rows stacked from the top, each stretched to the page width
local function newContent(parent)
  local c = CreateFrame("Frame", nil, parent)
  c.rows, c.y, c.refresh = {}, 0, {}
  function c:Add(frame, h)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -self.y)
    frame:SetPoint("RIGHT", self, "RIGHT", 0, 0)
    frame:SetHeight(h)
    self.y = self.y + h
    self.rows[#self.rows + 1] = frame
    self:SetHeight(math.max(1, self.y))
    return frame
  end
  function c:OnRefresh(fn) self.refresh[#self.refresh + 1] = fn end
  function c:Refresh() for _, fn in ipairs(self.refresh) do fn() end end
  return c
end

-- a settings row: title + description (texts in English, shown translated), the control on the right
local function row(c, title, desc, control, h, find)
  local r = T.settingRow(c, 600, title, type(desc) == "string" and desc or "", control, h or 46)
  c:Add(r, h or 46)
  r.find = find ~= false
  c:OnRefresh(function()
    r.title:SetText(L(title))
    r.desc:SetText(type(desc) == "function" and desc() or L(desc or ""))
  end)
  return r
end

-- a control with a Test button beside it
local function withTest(parent, control, onTest)
  local f = CreateFrame("Frame", nil, parent)
  local b = T.button(f, "", nil, 24, "btn")
  b.onClick = onTest
  control:SetParent(f)
  control:ClearAllPoints()
  b:SetPoint("RIGHT", f, "RIGHT", 0, 0)
  control:SetPoint("RIGHT", b, "LEFT", -12, 0)
  f:SetSize((control:GetWidth() or 100) + 12 + 70, 26)
  f.test = b
  return f
end

local function toggleRow(c, title, desc, key, after)
  local tg = T.toggle(c, function(on) S()[key] = on if after then after(on) end changed() end)
  row(c, title, desc, tg)
  c:OnRefresh(function() tg:Set(S()[key] and true or false) end)
  return tg
end

----------------------------------------------------------------------------------------------------
-- The table of calls (one page per group): Call | When | Voice | Popup | Sound | Test
----------------------------------------------------------------------------------------------------

local function soundOptions(current)
  local o = { { "dsd", L("DSD voice") } }
  local seen = {}
  for _, f in ipairs(DSD.Announce.customFiles or {}) do
    o[#o + 1] = { f.name, L("My file %s", f.name) }
    seen[f.name] = true
  end
  if current and current ~= "dsd" and not seen[current] then
    o[#o + 1] = { current, L("My file %s", current) .. " " .. L("(missing)") }
  end
  return o
end

local function callTable(c, page)
  local list = {}
  for _, call in ipairs(DSD.Announce.CALLS) do if call.page == page then list[#list + 1] = call end end
  local rowH = #list > 6 and 38 or 44
  local head = CreateFrame("Frame", nil, c)
  c:Add(head, 24)
  local function cols(f)
    local w = f:GetWidth() or 600
    -- Call | When | Voice | Popup | Sound | Test
    return { 12, 12 + 170, w - 12 - 70 - 150 - 12 - 60 - 60, w - 12 - 70 - 150 - 12 - 60, w - 12 - 70 - 150, w - 12 - 70 }
  end
  head.t = {}
  local titles = { "Call", "When", "Voice", "Popup", "Sound", "" }
  for i = 1, 6 do head.t[i] = T.text(head, 12, "dim", (i == 3 or i == 4) and "CENTER" or "LEFT") end
  head.line = head:CreateTexture(nil, "BORDER")
  head.line:SetHeight(1) head.line:SetPoint("BOTTOMLEFT", 6, 0) head.line:SetPoint("BOTTOMRIGHT", -6, 0)
  T.paint(function() T.solid(head.line, "line") end)
  local function placeHead()
    local x = cols(head)
    for i = 1, 6 do
      head.t[i]:ClearAllPoints()
      if i == 3 or i == 4 then head.t[i]:SetPoint("CENTER", head, "LEFT", x[i] + 30, 0)
      else head.t[i]:SetPoint("LEFT", head, "LEFT", x[i], 0) end
      head.t[i]:SetText(L(titles[i]))
    end
  end
  head:SetScript("OnSizeChanged", placeHead)
  c:OnRefresh(placeHead)
  for _, call in ipairs(list) do
    local r = CreateFrame("Frame", nil, c)
    c:Add(r, rowH)
    r.find, r.call = true, call
    r.hl = r:CreateTexture(nil, "BACKGROUND") r.hl:SetAllPoints() r.hl:Hide()
    
    r:EnableMouse(true)
    r:SetScript("OnEnter", function(self) self.hl:Show() end)
    r:SetScript("OnLeave", function(self) self.hl:Hide() end)
    r.line = r:CreateTexture(nil, "BORDER")
    r.line:SetHeight(1) r.line:SetPoint("BOTTOMLEFT", 6, 0) r.line:SetPoint("BOTTOMRIGHT", -6, 0)
    r.line:SetColorTexture(1, 1, 1, 0.05)
    r.name = T.text(r, 13, "ink")
    r.when = T.text(r, 12, "dim")
    r.new = T.text(r, 10.5, "gold")
    r.voice = T.toggle(r, function(on) DSD.Announce.setPref(call.id, "v", on) Settings.refresh() end)
    r.popup = T.toggle(r, function(on) DSD.Announce.setPref(call.id, "p", on) Settings.refresh() end)
    r.sound = T.dropdown(r, 150, soundOptions(), function(_, key) DSD.Announce.setPref(call.id, "s", key) Settings.refresh() end)
    r.test = T.button(r, "", 62, 24, "btn")
    r.test.onClick = function() DSD.Announce.testCall(call.id) end
    T.tip(r.sound, function() return L("Sound"), L("The DSD voice, or one of your own files (see Own sound files).") end)
    local function place()
      local x = cols(r)
      r.name:ClearAllPoints() r.name:SetPoint("LEFT", r, "LEFT", x[1], 0)
      r.new:ClearAllPoints() r.new:SetPoint("LEFT", r.name, "RIGHT", 6, 0)
      r.when:ClearAllPoints() r.when:SetPoint("LEFT", r, "LEFT", x[2], 0)
      r.when:SetWidth(math.max(60, x[3] - x[2] - 8))
      r.voice:ClearAllPoints() r.voice:SetPoint("CENTER", r, "LEFT", x[3] + 30, 0)
      r.popup:ClearAllPoints() r.popup:SetPoint("CENTER", r, "LEFT", x[4] + 30, 0)
      r.sound:ClearAllPoints() r.sound:SetPoint("LEFT", r, "LEFT", x[5], 0)
      r.test:ClearAllPoints() r.test:SetPoint("LEFT", r, "LEFT", x[6] + 4, 0)
    end
    r:SetScript("OnSizeChanged", place)
    c:OnRefresh(function()
      place()
      local p = DSD.Announce.pref(call.id)
      r.name:SetText(L(call.name))
      r.when:SetText(L(call.when))
      r.new:SetText(call.new and L("new") or "")
      r.voice:Set(p.v) r.popup:Set(p.p)
      r.sound:SetOptions(soundOptions(p.s))
      r.sound:SetKey(p.s or "dsd")
      r.test:SetLabel(L("Test"))
    end)
  end
end

----------------------------------------------------------------------------------------------------
-- The pages
----------------------------------------------------------------------------------------------------

local LOOKS = { { "modern", "Modern" }, { "blizzard", "Blizzard" }, { "grudge", "Grudge" } }
local PRESETS = { { "default", "Default", "Voice and popup for every call." }, { "fbonly", "First blood only", "Only the first kill of the day." },
  { "off", "Off", "No voice, no popup. DSD still counts." }, { "custom", "Custom", "Pick each call yourself." } }

local build = {}

function build.general(c)
  local lang = T.seg(c, { "English", "Deutsch" }, function(i) S().lang = i == 2 and "de" or "en" changed() end)
  row(c, "Language", "All texts in DSD. The voices stay English.", lang)
  c:OnRefresh(function() lang:Set(DSD.lang() == "de" and 2 or 1) end)
  local look = T.seg(c, { "Modern", "Blizzard", "Grudge" }, function(i) S().look = LOOKS[i][1] changed() end)
  row(c, "Look", "Colours of the DSD window.", look)
  c:OnRefresh(function()
    look:SetLabels({ L("Modern"), L("Blizzard"), L("Grudge") })
    for i, l in ipairs(LOOKS) do if l[1] == S().look then look:Set(i) end end
  end)
  local size = T.slider(c, 160, 60, 150, 5, "%d%%", function(v) S().uiScale = v changed() end)
  row(c, "Window size", "Makes text and buttons bigger or smaller.", size)
  c:OnRefresh(function() size:Set(S().uiScale or 100) end)
  toggleRow(c, "Minimap button", "Click it to open DSD.", "minimap")
  toggleRow(c, "Count battlegrounds", "Off: only open-world fights count.", "countBG")
end

function build.calls(c)
  -- the presets
  local box = CreateFrame("Frame", nil, c)
  c:Add(box, 112)
  box.h = T.text(box, 13.5, "gold")
  box.h:SetPoint("TOPLEFT", 12, -6)
  box.cards = {}
  for i, p in ipairs(PRESETS) do
    local b = DSD.UI.presetCard(box, 140, 68)
    b.def = p
    b.onClick = function() DSD.Announce.setPreset(p[1]) Settings.refresh() end
    box.cards[i] = b
  end
  local function place()
    local w = (box:GetWidth() or 600) - 24
    local cw = (w - 3 * 8) / 4
    for i, b in ipairs(box.cards) do
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", box, "TOPLEFT", 12 + (i - 1) * (cw + 8), -28)
      b:SetSize(cw, 72)
      b.d:SetWidth(cw - 20)
    end
  end
  box:SetScript("OnSizeChanged", place)
  local rest = {}
  c:OnRefresh(function()
    place()
    box.h:SetText(L("How much should DSD say?"))
    local pre = S().preset or "default"
    for _, b in ipairs(box.cards) do b:SetCard(L(b.def[2]), L(b.def[3]), pre == b.def[1]) end
    for _, r in ipairs(rest) do r:SetAlpha(pre == "off" and 0.45 or 1) end
  end)
  local vol = T.slider(c, 150, 0, 100, 25, "%d%%", function(v) S().volume = v S().sound = v > 0 end)
  local volT = withTest(c, vol, function() DSD.Announce.testCall("mega_kill") end)
  rest[#rest + 1] = row(c, "Volume", "How loud the announcer is.", volT)
  c:OnRefresh(function() vol:Set(S().sound == false and 0 or (S().volume or 100)) volT.test:SetLabel(L("Test")) end)
  local SETS = { { "classic", "Classic lines" }, { "new", "New lines" }, { "mixed", "Mixed" } }
  local vs = T.dropdown(c, 170, {}, function(_, key) S().voiceSet = key end)
  rest[#rest + 1] = row(c, "Voice lines", function()
    local k = S().voiceSet
    if k == "classic" then return L("Classic: only the lines DSD had before 4.0.0.") end
    if k == "new" then return L("New: only the new lines. Between milestones it stays quiet.") end
    return L("Mixed: new lines play where there is one, else the classic ones.")
  end, vs)
  c:OnRefresh(function()
    local o = {}
    for i, x in ipairs(SETS) do o[i] = { x[1], L(x[2]) } end
    vs:SetOptions(o) vs:SetKey(S().voiceSet or "mixed")
  end)
  local DC = { { "male", "Male voice" }, { "female", "Female voice" }, { "mixed", "Both" }, { "off", "Off" } }
  local dc = T.dropdown(c, 170, {}, function(_, key) S().deathCalls = key end)
  rest[#rest + 1] = row(c, "Death comments", "Who comments when you die.", dc)
  c:OnRefresh(function()
    local o = {}
    for i, x in ipairs(DC) do o[i] = { x[1], L(x[2]) } end
    dc:SetOptions(o) dc:SetKey(S().deathCalls or "mixed")
  end)
  local fr = T.toggle(c, function(on) S().friendPopups = on S().friendSounds = on end)
  rest[#rest + 1] = row(c, "Friends' kills", "Hear and see the big calls of your friends too.", fr)
  c:OnRefresh(function() fr:Set(S().friendPopups ~= false) end)
  -- the way to the detailed pages
  local more = CreateFrame("Frame", nil, c)
  c:Add(more, 40)
  more.t = T.text(more, 12, "dim")
  more.t:SetPoint("LEFT", 12, 0)
  more.b = T.button(more, "", nil, 24, "quiet")
  more.b:SetPoint("LEFT", more.t, "RIGHT", 8, 0)
  more.b.onClick = function() S().showAll = true Settings.open("fb") end
  c:OnRefresh(function()
    more:SetShown(not S().showAll)
    more.t:SetText(L("Want to set every call on its own?"))
    more.b:SetLabel(L("Show all settings"), true)
  end)
end

for _, key in ipairs({ "fb", "streaks", "miles", "special", "deaths" }) do
  build[key] = function(c) callTable(c, key) end
end

function build.multi(c)
  callTable(c, "multi")
  local sl = T.slider(c, 160, 8, 30, 1, "%d s", function(v) S().multiWindow = v end)
  row(c, "Time between kills", "How fast the next kill must follow.", sl)
  c:OnRefresh(function() sl:Set(S().multiWindow or 18) end)
end

function build.fcalls(c)
  toggleRow(c, "Same as my calls", "Your friends' kills use your own setup.", "friendAnnouncer")
  callTable(c, "fcalls")
end

function build.own(c)
  local card = T.card(c)
  c:Add(card, 112)
  card:ClearAllPoints()
  card:SetPoint("TOPLEFT", c, "TOPLEFT", 12, 0)
  card:SetPoint("RIGHT", c, "RIGHT", -12, 0)
  card.h = T.text(card, 13.5, "gold") card.h:SetPoint("TOPLEFT", 10, -8)
  card.l = {}
  for i = 1, 4 do
    card.l[i] = T.text(card, 12, "ink")
    card.l[i]:SetPoint("TOPLEFT", 10, -10 - i * 19)
  end
  local gap = CreateFrame("Frame", nil, c)
  c:Add(gap, 10)
  local list = CreateFrame("Frame", nil, c)
  c:Add(list, 46)
  list.rows = {}
  list.none = T.wrap(T.text(list, 12, "dim"), 560)
  list.none:SetPoint("TOPLEFT", 12, -6)
  c:OnRefresh(function()
    card.h:SetText(L("How it works"))
    card.l[1]:SetText(L("1. Name your files 01, 02, 03 and so on. Only .ogg and .mp3 work."))
    card.l[2]:SetText(L("2. Put them into the folder %s.", T.color("AddOns/DSD/Media/Custom", "gold")))
    card.l[3]:SetText(L("3. Close the game completely and start it again."))
    card.l[4]:SetText(L("4. Pick the file in the Sound column of any call."))
    local files = DSD.Announce.customFiles or {}
    list.none:SetShown(#files == 0)
    list.none:SetText(L("No files found yet. DSD looks for 01 to %d when the game starts.", DSD.Announce.MAX_CUSTOM))
    for i, f in ipairs(files) do
      local r = list.rows[i]
      if not r then
        local b = T.button(list, "", 62, 24, "btn")
        r = T.settingRow(list, 600, "", "", b, 46)
        r.b = b
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(i - 1) * 46)
        r:SetPoint("RIGHT", list, "RIGHT", 0, 0)
        list.rows[i] = r
      end
      r.b.onClick = function() DSD.Announce.testFile(f.name) end
      r.b:SetLabel(L("Test"))
      r.title:SetText(L("My file %s", f.name) .. T.color("  " .. (f.file:match("[^\\]+$") or ""), "dim"))
      local used = DSD.Announce.usedBy(f.name)
      local names = {}
      for _, call in ipairs(used) do names[#names + 1] = L(call.name) end
      r.desc:SetText(#names > 0 and L("Used for %s", table.concat(names, ", ")) or L("Not used yet"))
      r:Show()
    end
    for i = #files + 1, #list.rows do list.rows[i]:Hide() end
    local h = math.max(46, #files * 46)
    list:SetHeight(h)
    c.y = 112 + 10 + h
    c:SetHeight(c.y)
  end)
end

function build.popups(c)
  local test = CreateFrame("Frame", nil, c)
  c:Add(test, 40)
  test.t = T.text(test, 12, "dim")
  test.t:SetPoint("LEFT", 12, 0)
  test.b = T.button(test, "", nil, 24, "btn")
  test.b:SetPoint("RIGHT", -12, 0)
  test.b.onClick = function() DSD.Announce.testCall("mega_kill") end
  c:OnRefresh(function()
    test.t:SetText(L("Try it: a test popup shows in the middle of your screen."))
    test.b:SetLabel(L("Show a test popup"))
  end)
  toggleRow(c, "Show popups", "Off: you only hear the voice.", "popups")
  toggleRow(c, "Trophy popups", "A popup when you earn a trophy.", "trophyPopups")
  local STY = { { "fire", "Fire" }, { "modern", "Modern" }, { "classic", "Blizzard" } }
  local st = T.dropdown(c, 150, {}, function(_, key) S().popupStyle = key end)
  row(c, "Style", "Fire is the classic DSD popup.", st)
  c:OnRefresh(function()
    local o = {}
    for i, x in ipairs(STY) do o[i] = { x[1], L(x[2]) } end
    st:SetOptions(o) st:SetKey(S().popupStyle or "fire")
  end)
  local sz = T.slider(c, 160, 50, 150, 5, "%d%%", function(v) S().popupScale = v DSD.Announce.place() end)
  row(c, "Size", "How big the popup is.", sz)
  c:OnRefresh(function() sz:Set(S().popupScale or 100) end)
  local du = T.slider(c, 160, 1, 6, 0.5, "%.1f s", function(v) S().popupDuration = v end)
  row(c, "How long", "Time until the popup fades.", du)
  c:OnRefresh(function() du:Set(S().popupDuration or 2.5) end)
  local mv = CreateFrame("Frame", nil, c)
  mv:SetSize(220, 26)
  mv.b = T.button(mv, "", nil, 24, "btn")
  mv.b:SetPoint("RIGHT", 0, 0)
  mv.r = T.button(mv, "", nil, 24, "quiet")
  mv.r:SetPoint("RIGHT", mv.b, "LEFT", -12, 0)
  mv.b.onClick = function()
    if DSD.Announce.moving then DSD.Announce.lock() else DSD.Announce.unlock() end
    Settings.refresh()
  end
  mv.r.onClick = function() DSD.Announce.resetPosition() end
  row(c, "Position", "Drag the popup to where you want it.", mv)
  c:OnRefresh(function()
    mv.b:SetLabel(DSD.Announce.moving and L("Done") or L("Move popup"))
    mv.r:SetLabel(L("Reset"), true)
  end)
end

function build.mapp(c)
  local VIEWS = { { "me", "My zones" }, { "friends", "Friends' zones" } }
  local v = T.dropdown(c, 170, {}, function(_, key) S().mapView = key end)
  row(c, "Open map with", "You can always switch at the top of the map.", v)
  c:OnRefresh(function()
    local o = {}
    for i, x in ipairs(VIEWS) do o[i] = { x[1], L(x[2]) } end
    v:SetOptions(o) v:SetKey(S().mapView or "me")
  end)
  local sw = CreateFrame("Frame", nil, c)
  sw:SetSize(#DSD.MAP_COLORS * 31, 22)
  sw.b = {}
  for i, col in ipairs(DSD.MAP_COLORS) do
    local b = CreateFrame("Button", nil, sw)
    b:SetSize(26, 20)
    b:SetPoint("LEFT", (i - 1) * 31, 0)
    b.t = b:CreateTexture(nil, "ARTWORK") b.t:SetAllPoints() b.t:SetColorTexture(col[1], col[2], col[3], 1)
    T.border(b, "black")
    b:SetScript("OnClick", function()
      S().mapColor = i
      if DSD.Sync then DSD.Sync.statsChanged() end
      changed()
    end)
    sw.b[i] = b
  end
  row(c, "My map colour", "Your friends see your zones in this colour.", sw)
  c:OnRefresh(function()
    for i, b in ipairs(sw.b) do T.setBorder(b, (S().mapColor or 1) == i and "white" or "black") end
  end)
  toggleRow(c, "Win-back challenges", "A goal for zones where you die a lot.", "challenges")
  toggleRow(c, "Weekly challenge", "One extra goal for the whole group.", "weekly")
  toggleRow(c, "Bounty", "Hunt the enemy who kills your group most.", "bounty")
end

function build.data(c)
  local add = T.button(c, "", nil, 24, "btn")
  add.onClick = function() DSD.UI.openManual() end
  row(c, "Add a fight by hand", "For kills DSD could not see.", add)
  local demo = T.toggle(c, function(on)
    DSD.Demo.set(on)
    DSD.UI.say(on and L("Sample data on: made-up fights and friends. Your real data is safe and still counts.")
      or L("Sample data off: your real data is back."))
  end)
  row(c, "Try with sample data", "Shows made-up fights. Yours stay safe.", demo)
  local del = T.button(c, "", nil, 24, "danger")
  del.onClick = function() Settings.confirmDelete() end
  row(c, "Delete everything", "Removes all fights and friends. Asks you first.", del)
  local about = T.button(c, "", nil, 24, "btn")
  about.onClick = function() Settings.open("about") end
  row(c, "About DSD", function() return L("Version %s, credits and links.", DSD.VERSION) end, about)
  local sync = T.button(c, "", nil, 24, "btn")
  sync.onClick = function() DSD.Sync.forceAll() DSD.UI.say(L("Asking your friends for their kills and stats.")) end
  row(c, "Ask friends again", "Fetches your friends' newest fights now. Normally this runs by itself.", sync)
  c:OnRefresh(function()
    add:SetLabel(L("Add fight")) del:SetLabel(L("Delete")) about:SetLabel(L("Open")) sync:SetLabel(L("Ask now"))
    demo:Set(DSD.Demo.on and true or false)
  end)
end

----------------------------------------------------------------------------------------------------
-- About DSD: the same page in all four addons of the WASD AddOn Suite (texts, list and links: Suite.lua)
----------------------------------------------------------------------------------------------------

local MEDIA = T.MEDIA

-- read-only text field: the link can be selected and copied with Ctrl+C
local function linkBox(parent, url)
  local e = T.input(parent, 340, "")
  e:SetText(url)
  e:SetCursorPosition(0)
  e:HookScript("OnTextChanged", function(self, user) if user then self:SetText(url) self:HighlightText() end end)
  e:HookScript("OnEditFocusGained", function(self) self:HighlightText() end)
  return e
end

function build.about(c)
  local Suite = DSD.Suite
  local PAD = 12
  local logo = c:CreateTexture(nil, "ARTWORK")
  logo:SetTexture(MEDIA .. "Logo")
  logo:SetSize(56, 56)
  logo:SetPoint("TOPLEFT", PAD, -6)
  c.name = T.text(c, 17, "gold")
  c.name:SetPoint("TOPLEFT", logo, "TOPRIGHT", 12, -2)
  c.version = T.text(c, 12, "dim")
  c.version:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -3)
  local wasd = c:CreateTexture(nil, "ARTWORK")
  wasd:SetTexture(MEDIA .. "Suite\\WASD")
  wasd:SetSize(16, 16)
  wasd:SetPoint("TOPLEFT", c.version, "BOTTOMLEFT", 0, -3)
  c.suite = T.text(c, 12.5, "gold")
  c.suite:SetPoint("LEFT", wasd, "RIGHT", 6, 0)
  c.paras = {}
  for i = 1, 3 do c.paras[i] = T.wrap(T.text(c, 12.5, "ink")) end
  c.listTitle = T.text(c, 15, "gold")
  c.addons = {}
  for i, a in ipairs(Suite.ADDONS) do
    local r = CreateFrame("Frame", nil, c)
    r:SetHeight(40)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetTexture(MEDIA .. "Suite\\" .. a.key)
    r.icon:SetSize(30, 30)
    r.icon:SetPoint("LEFT", 0, 0)
    r.name = T.text(r, 13, "ink")
    r.name:SetPoint("TOPLEFT", 40, -5)
    r.name:SetText(a.key .. " - " .. a.name)
    r.cmd = T.text(r, 13, "gold")
    r.cmd:SetPoint("LEFT", r.name, "RIGHT", 8, 0)
    r.cmd:SetText(a.cmd)
    r.desc = T.text(r, 11.5, "dim")
    r.desc:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
    c.addons[i] = r
  end
  c.links = {}
  for i, l in ipairs(Suite.LINKS) do
    local r = CreateFrame("Frame", nil, c)
    r:SetHeight(28)
    r.label = T.text(r, 12.5, "ink")
    r.label:SetPoint("LEFT", 0, 0)
    r.box = linkBox(r, l.url)
    r.box:SetPoint("LEFT", 230, 0)
    c.links[i] = r
  end
  c.copy = T.text(c, 11.5, "dim")
  c.credits = T.wrap(T.text(c, 11.5, "dim"))
  c.ai = T.wrap(T.text(c, 11.5, "dim"))

  c:OnRefresh(function()
    local lang = DSD.lang()
    local w = (c:GetWidth() or 0) - 2 * PAD
    if w < 300 then w = 640 end
    c.name:SetText("DSD - " .. DSD.TAGLINE)
    c.version:SetText(L("Version %s", DSD.VERSION) .. "  ·  /dsd")
    c.suite:SetText(Suite.text("partOf", lang))
    local y = 78
    local function put(fs, gap)
      fs:ClearAllPoints()
      fs:SetPoint("TOPLEFT", PAD, -y)
      fs:SetWidth(w)
      y = y + math.ceil(fs:GetStringHeight() or 14) + gap
    end
    local function place(r)
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", PAD, -y)
      r:SetWidth(w)
      y = y + r:GetHeight()
    end
    for i, t in ipairs({ Suite.text("hello", lang), Suite.story("DSD", lang), Suite.text("why", lang) }) do
      c.paras[i]:SetText(t)
      put(c.paras[i], 8)
    end
    y = y + 8
    c.listTitle:SetText(Suite.text("listTitle", lang))
    put(c.listTitle, 4)
    for i, a in ipairs(Suite.ADDONS) do
      c.addons[i].desc:SetText(Suite.label(a, lang))
      place(c.addons[i])
    end
    y = y + 12
    for i, l in ipairs(Suite.LINKS) do
      c.links[i].label:SetText(Suite.label(l, lang))
      place(c.links[i])
    end
    y = y + 4
    c.copy:SetText(L("Click a link and press Ctrl+C to copy it."))
    put(c.copy, 14)
    c.credits:SetText(L("Credits: the popup effects, effect sounds, the hex map and its zone art come from Grudgekeeper by vebjorn (MIT licence, see LICENSE-Grudgekeeper.txt). Thank you!"))
    put(c.credits, 8)
    c.ai:SetText(Suite.text("ai", lang))
    put(c.ai, 8)
    c:SetHeight(y)
  end)
end

----------------------------------------------------------------------------------------------------
-- Delete everything: asks first
----------------------------------------------------------------------------------------------------

function Settings.confirmDelete()
  local ui = Settings.ui
  if DSD.Demo and DSD.Demo.on then DSD.UI.say(L("Sample data is on. Switch it off first.")) return end
  local p = ui.confirm
  if not p then
    p = T.box(ui.page, "win", "edge")
    p:SetSize(400, 150)
    p:SetPoint("CENTER", ui.page, "CENTER", 0, 20)
    p:SetFrameLevel(ui.page:GetFrameLevel() + 30)
    p:EnableMouse(true)
    p.title, p.desc = T.heading(p, 16)
    p.title:SetPoint("TOPLEFT", 14, -14)
    T.wrap(p.desc, 370)
    p.desc:SetJustifyV("TOP")
    p.no = T.button(p, "", 110, 28, "btn")
    p.no:SetPoint("BOTTOMRIGHT", -14, 14)
    p.no.onClick = function() p:Hide() end
    p.yes = T.button(p, "", 150, 28, "danger")
    p.yes:SetPoint("RIGHT", p.no, "LEFT", -10, 0)
    p.yes.onClick = function()
      p:Hide()
      wipe(DSDDB.records) wipe(DSDDB.best) wipe(DSDDB.friends) wipe(DSDDB.runs) wipe(DSDDB.liberated)
      Core.loadRun()
      DSD.UI.say(L("Everything deleted on this computer. Your friends keep their own data."))
      Core.changed()
    end
    ui.confirm = p
  end
  p.title:SetText(L("Delete everything?"))
  p.desc:SetText(L("All fights and friends on this computer are removed. This cannot be undone. Your friends keep their own data."))
  p.no:SetLabel(L("Cancel"))
  p.yes:SetLabel(L("Yes, delete all"))
  p:Show()
end

----------------------------------------------------------------------------------------------------
-- The tab
----------------------------------------------------------------------------------------------------

function Settings.build(page, UI)
  local ui = { page = page, contents = {} }
  Settings.ui = ui
  page.current = "general"
  -- the tree
  local tree = CreateFrame("Frame", nil, page)
  ui.tree = tree
  tree:SetPoint("TOPLEFT") tree:SetPoint("BOTTOMLEFT")
  tree:SetWidth(TREE_W)
  tree.bg = tree:CreateTexture(nil, "BACKGROUND") tree.bg:SetAllPoints()
  tree.edge = tree:CreateTexture(nil, "BORDER")
  tree.edge:SetWidth(1) tree.edge:SetPoint("TOPRIGHT") tree.edge:SetPoint("BOTTOMRIGHT")
  T.paint(function() T.solid(tree.bg, "well") T.solid(tree.edge, "line") end)
  ui.search = T.input(tree, TREE_W - 20, "")
  ui.search:SetPoint("TOPLEFT", 10, -10)
  ui.search.onChange = function(text) ui.query = text Settings.refresh() end
  ui.items = {}
  for _, p in ipairs(PAGES) do
    local b = CreateFrame("Button", nil, tree)
    b:SetHeight(p.kid and 22 or 28)
    b.bg = b:CreateTexture(nil, "BACKGROUND") b.bg:SetAllPoints()
    b.bar = b:CreateTexture(nil, "ARTWORK") b.bar:SetWidth(3) b.bar:SetPoint("TOPLEFT") b.bar:SetPoint("BOTTOMLEFT")
    b.hl = T.hover(b) b.hl:SetAllPoints()
    T.paint(function() T.solid(b.bar, "gold") end)
    b.label = T.text(b, p.kid and 12 or 13, "ink")
    b.label:SetPoint("LEFT", p.kid and 26 or 14, 0)
    b.key = p.key
    b:SetScript("OnClick", function() Settings.open(p.key) end)
    ui.items[#ui.items + 1] = b
  end
  ui.all = T.toggle(tree, function(on)
    S().showAll = on
    if not on and BY[page.current].kid then page.current = "calls" end
    Settings.refresh()
  end)
  ui.all:SetPoint("BOTTOMLEFT", 14, 50)
  ui.allLabel = T.text(tree, 12.5, "ink")
  ui.allLabel:SetPoint("LEFT", ui.all, "RIGHT", 10, 0)
  ui.allLine = tree:CreateTexture(nil, "BORDER")
  ui.allLine:SetHeight(1)
  ui.allLine:SetPoint("BOTTOMLEFT", 0, 80) ui.allLine:SetPoint("BOTTOMRIGHT", 0, 80)
  T.paint(function() T.solid(ui.allLine, "line") end)
  -- the suite line: a click opens the About page
  ui.suite = CreateFrame("Button", nil, tree)
  ui.suite:SetHeight(40)
  ui.suite:SetPoint("BOTTOMLEFT") ui.suite:SetPoint("BOTTOMRIGHT", -1, 0)
  ui.suite.hl = T.hover(ui.suite) ui.suite.hl:SetAllPoints()
  ui.suite.label = T.wrap(T.text(ui.suite, 11.5, "dim"), TREE_W - 36)
  ui.suite.label:SetPoint("LEFT", 14, 0)
  ui.suite:SetScript("OnClick", function() Settings.open("about") end)
  T.tip(ui.all, function() return L("Show all settings"), L("Adds a page for every single call and for your own sound files.") end)

  -- the page
  local right = CreateFrame("Frame", nil, page)
  ui.right = right
  right:SetPoint("TOPLEFT", tree, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
  ui.title, ui.desc = T.heading(right)
  ui.title:SetPoint("TOPLEFT", 16, -12)
  ui.scroll = T.scroll(right)
  ui.scroll:SetPoint("TOPLEFT", 4, -54)
  ui.scroll:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", -8, 44)
  ui.foot = T.text(right, 12, "dim")
  ui.foot:SetPoint("BOTTOMLEFT", 16, 18)
  ui.reset = T.button(right, "", nil, 24, "btn")
  ui.reset:SetPoint("BOTTOMRIGHT", -14, 12)
  ui.reset.onClick = function() Settings.resetPage(page.current) end
  -- search results
  ui.results = CreateFrame("Frame", nil, ui.scroll.child)
  ui.results:SetPoint("TOPLEFT") ui.results:SetPoint("RIGHT")
  ui.resultRows = {}
  ui.noResult = T.text(ui.results, 12, "dim")
  ui.noResult:SetPoint("TOPLEFT", 12, -8)

  page.Refresh = function() Settings.refresh() end
end

local function content(key)
  local ui = Settings.ui
  local c = ui.contents[key]
  if not c then
    c = newContent(ui.scroll.child)
    c:SetPoint("TOPLEFT", ui.scroll.child, "TOPLEFT", 0, 0)
    c:SetPoint("RIGHT", ui.scroll.child, "RIGHT", -6, 0)
    build[key](c)
    c:Hide()
    ui.contents[key] = c
  end
  return c
end
Settings.content = content

function Settings.open(key)
  local ui = Settings.ui
  if not ui then return end
  if BY[key] and BY[key].kid then S().showAll = true end
  ui.page.current = BY[key] and key or "general"
  ui.query = nil
  ui.search:SetText("")
  ui.search:ClearFocus()
  ui.scroll:SetVerticalScroll(0)
  if DSD.UI.activeTab ~= "settings" then DSD.UI.selectTab("settings") else Settings.refresh() end
end

function Settings.resetPage(key)
  local s = S()
  for _, k in ipairs(RESET[key] or {}) do
    local d = Core.DEFAULTS[k]
    if type(d) == "table" then d = {} end
    s[k] = d
  end
  if key == "calls" then s.preset = "default" DSD.Announce.setPreset("default") end
  if BY[key] and (BY[key].kid or key == "own") and key ~= "own" then DSD.Announce.resetCalls(key) end
  if key == "popups" then DSD.Announce.place() end
  if key == "mapp" and DSD.Sync then DSD.Sync.statsChanged() end
  changed()
end

-- search: every row whose title matches, with the page it is on; a click opens that page
local function search(q)
  local ui = Settings.ui
  q = q:lower()
  local hits = {}
  for _, p in ipairs(PAGES) do
    local c = content(p.key)
    c:Refresh()
    for _, r in ipairs(c.rows) do
      local text = r.call and (L(r.call.name) .. " " .. L(r.call.when)) or (r.title and r.find and r.title:GetText())
      if text and text:lower():find(q, 1, true) then
        hits[#hits + 1] = { page = p, title = r.call and L(r.call.name) or r.title:GetText(),
          desc = r.call and L(r.call.when) or r.desc:GetText() }
      end
    end
  end
  local y = 0
  for i, h in ipairs(hits) do
    local b = ui.resultRows[i]
    if not b then
      b = CreateFrame("Button", nil, ui.results)
      b:SetHeight(40)
      b.hl = T.hover(b) b.hl:SetAllPoints()
      
      b.t = T.text(b, 13, "ink") b.t:SetPoint("TOPLEFT", 12, -5)
      b.d = T.text(b, 11.5, "dim") b.d:SetPoint("TOPLEFT", b.t, "BOTTOMLEFT", 0, -3)
      b.p = T.text(b, 12, "gold", "RIGHT") b.p:SetPoint("RIGHT", -12, 0)
      b.line = b:CreateTexture(nil, "BORDER")
      b.line:SetHeight(1) b.line:SetPoint("BOTTOMLEFT") b.line:SetPoint("BOTTOMRIGHT")
      b.line:SetColorTexture(1, 1, 1, 0.05)
      ui.resultRows[i] = b
    end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", ui.results, "TOPLEFT", 0, -y)
    b:SetPoint("RIGHT", ui.results, "RIGHT", 0, 0)
    b.t:SetText(h.title)
    b.d:SetText(h.desc or "")
    b.p:SetText(L(h.page.name) .. "  >")
    b:SetScript("OnClick", function() Settings.open(h.page.key) end)
    b:Show()
    y = y + 40
  end
  for i = #hits + 1, #ui.resultRows do ui.resultRows[i]:Hide() end
  ui.noResult:SetShown(#hits == 0)
  ui.noResult:SetText(L("Nothing found. Try a shorter word."))
  ui.results:SetHeight(math.max(30, y))
  return ui.results:GetHeight()
end

function Settings.refresh()
  local ui = Settings.ui
  if not ui or not ui.page:IsShown() then return end
  local page = ui.page
  local s = S()
  local all = s.showAll and true or false
  if BY[page.current].kid and not all then page.current = "calls" end
  -- the tree
  ui.search:SetHint(L("Search settings"))
  local q = ui.query and ui.query ~= "" and ui.query or nil
  local y = -44
  for _, b in ipairs(ui.items) do
    local p = BY[b.key]
    local show = all or not p.kid
    b:SetShown(show)
    if show then
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", ui.tree, "TOPLEFT", 0, y)
      b:SetPoint("RIGHT", ui.tree, "RIGHT", -1, 0)
      y = y - (p.kid and 22 or 28)
      local on = not q and page.current == b.key
      b.label:SetText(L(p.name))
      T.setColor(b.label, on and "gold" or (p.kid and "dim" or "ink"))
      if on then T.solid(b.bg, "sel") b.bar:Show() else b.bg:SetColorTexture(0, 0, 0, 0) b.bar:Hide() end
    end
  end
  ui.all:Set(all)
  ui.allLabel:SetText(L("Show all settings"))
  ui.suite.label:SetText((DSD.Suite.text("partOf", DSD.lang()):gsub(" (%S+ 3mbr4ce)$", "\n%1")))
  -- the page
  for key, c in pairs(ui.contents) do c:SetShown(not q and key == page.current) end
  ui.results:SetShown(q ~= nil)
  ui.foot:SetShown(not q and page.current ~= "about")
  ui.reset:SetShown(not q and (RESET[page.current] ~= nil or (BY[page.current].kid and page.current ~= "own")))
  local h
  if q then
    ui.title:SetText(L("Search"))
    ui.desc:SetText(L("Settings that match your word."))
    h = search(q)
    for _, c in pairs(ui.contents) do c:Hide() end
  else
    local p = BY[page.current]
    ui.title:SetText(L(p.title))
    ui.desc:SetText(L(p.desc))
    local c = content(page.current)
    c:Show()
    c:Refresh()
    h = c:GetHeight()
  end
  ui.foot:SetText(L("Changes are saved right away."))
  ui.reset:SetLabel(L("Reset this page"))
  ui.scroll.child:SetHeight(math.max(1, h or 1))
  ui.scroll:Update()
end
