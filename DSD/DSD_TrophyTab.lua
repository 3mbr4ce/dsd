-- DSD: Deal Some Death - the Trophies tab (4.1.0): your collection, like achievements. Earned trophies light up
-- with the date, the rest show how far you are; every card has a tooltip with your progress and what is missing.
-- Click a trophy for the details: who holds it or has earned it, and a progress bar for every friend.
-- The trophies themselves are in DSD_Trophies.lua.
local ADDON, DSD = ...
local Core, Stats, T, UI = DSD.Core, DSD.Stats, DSD.Theme, DSD.UI
local L = function(...) return DSD.L(...) end
local Tr = DSD.Trophies

local CARD_H, GAP, DETAIL_W = 60, 8, 300

-- "Earned 31.12.2026", or "Earned before 4.1.0" for what you had when trophies started to keep dates
local function earnedText(t)
  if t == 0 then return L("Earned before 4.1.0") end
  return L("Earned %s", date("%d.%m.%Y", t))
end

local function groupName(t)
  if Tr.kind(t) == "cup" then return t.group == "fun" and L("Just for fun") .. " · " .. L("Cup") or L("Cup") end
  return t.group == "fun" and L("Just for fun") or L("Goal")
end

-- the line on a card: what you have of it
local function statusOf(t, st)
  if Tr.kind(t) == "cup" then
    if st.done then return T.color(L("You hold it"), "gold") end
    local h = st.holder
    local s = h and L("Held by %s", T.classText(h.who, UI.classOf(h.who))) or T.color(L("Nobody yet"), "dim")
    if st.earned then s = s .. T.color("  ·  " .. L("you held it before"), "dim") end
    return s
  end
  if st.earned then return T.color(earnedText(st.earned), "gold") end
  if st.done then return T.color(L("Done"), "gold") end
  return L("%s of %s", Tr.fmt(t, st.cur), Tr.fmt(t, st.goal))
end

-- the tooltip of a card
local function tipOf(t, who)
  local st = Tr.state(t, who)
  local lines = { L(t.desc), " ", L(t.how), " " }
  if Tr.kind(t) == "cup" then
    lines[#lines + 1] = L("Yours: %s", Tr.fmt(t, st.cur))
  else
    lines[#lines + 1] = L("Yours: %s of %s", Tr.fmt(t, st.cur), Tr.fmt(t, st.goal))
  end
  lines[#lines + 1] = Tr.missing(t, who)
  if st.earned then lines[#lines + 1] = earnedText(st.earned) end
  lines[#lines + 1] = " "
  lines[#lines + 1] = Tr.countsText(t)
  lines[#lines + 1] = L("Click for everyone's progress.")
  return L(t.title), table.concat(lines, "\n")
end

local function newBadge(parent)
  local b = CreateFrame("Frame", nil, parent)
  b:SetSize(34, 14)
  b.bg = b:CreateTexture(nil, "ARTWORK")
  b.bg:SetAllPoints()
  T.paint(function() T.solid(b.bg, "gold") end)
  b.t = T.text(b, 9.5, "goI", "CENTER")
  b.t:SetPoint("CENTER", 0, 0)
  b.t:SetText("NEW")
  return b
end

function UI.buildTrophies(page)
  page.set = 1            -- 1 = every set, 2 = Set 1, 3 = Set 2 ...
  page.title, page.desc = T.heading(page)
  page.title:SetPoint("TOPLEFT", 14, -12)
  local labels = { "All" }
  for _, s in ipairs(Tr.SETS) do labels[#labels + 1] = s.name end
  page.seg = T.seg(page, labels, function(i) page.set = i page:Refresh() end)
  page.seg:SetPoint("TOPRIGHT", -14, -14)

  -- the collection's total
  local top = T.card(page)
  page.top = top
  top:SetPoint("TOPLEFT", 14, -54) top:SetPoint("TOPRIGHT", -14, -54)
  top:SetHeight(40)
  top.t = T.text(top, 14, "gold") top.t:SetPoint("LEFT", 12, 0)
  top.bar = T.bar(top, 6, "gold")
  top.bar:SetPoint("LEFT", top.t, "RIGHT", 14, 0) top.bar:SetWidth(180)
  top.sets = T.text(top, 12, "dim", "RIGHT") top.sets:SetPoint("RIGHT", -12, 0)

  -- the cards
  page.list = T.scroll(page)
  page.list:SetPoint("TOPLEFT", 14, -102)
  page.list:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -(14 + DETAIL_W + 12), 12)
  page.cards, page.heads = {}, {}

  local function card(n)
    local c = page.cards[n]
    if c then return c end
    c = T.box(page.list.child, "card", "line", "Button")
    c:SetHeight(CARD_H)
    c.hl = T.hover(c, 0.06)
    c.icon = c:CreateTexture(nil, "ARTWORK")
    c.icon:SetTexture(T.MEDIA .. "diamond")
    c.icon:SetSize(16, 16)
    c.icon:SetPoint("TOPLEFT", 9, -9)
    c.t = T.text(c, 12.5, "ink") c.t:SetPoint("TOPLEFT", 32, -8) c.t:SetPoint("RIGHT", c, "RIGHT", -46, 0)
    c.d = T.text(c, 11.5, "dim") c.d:SetPoint("TOPLEFT", c.t, "BOTTOMLEFT", 0, -2) c.d:SetPoint("RIGHT", c, "RIGHT", -9, 0)
    c.x = T.text(c, 11.5, "ink") c.x:SetPoint("TOPLEFT", c.d, "BOTTOMLEFT", 0, -3) c.x:SetPoint("RIGHT", c, "RIGHT", -9, 0)
    c.bar = T.bar(c, 3, "gold") c.bar:SetPoint("BOTTOMLEFT", 32, 6) c.bar:SetPoint("BOTTOMRIGHT", -9, 6)
    c.new = newBadge(c) c.new:SetPoint("TOPRIGHT", -6, -6)
    c:SetScript("OnClick", function(self) page.sel = self.trophy.id page:Refresh() end)
    T.tip(c, function(self) if self.trophy then return tipOf(self.trophy, UI.profileName()) end end)
    page.cards[n] = c
    return c
  end

  -- the trophy's details
  local dt = T.card(page)
  page.detail = dt
  dt:SetPoint("TOPRIGHT", page, "TOPRIGHT", -14, -102)
  dt:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -14, 12)
  dt:SetWidth(DETAIL_W)
  local IW = DETAIL_W - 24
  dt.title = T.text(dt, 17, "gold") dt.title:SetPoint("TOPLEFT", 12, -12) dt.title:SetWidth(IW)
  dt.kind = T.text(dt, 11.5, "dim") dt.kind:SetPoint("TOPLEFT", dt.title, "BOTTOMLEFT", 0, -3)
  dt.desc = T.wrap(T.text(dt, 12.5, "ink"), IW) dt.desc:SetPoint("TOPLEFT", dt.kind, "BOTTOMLEFT", 0, -10)
  dt.how = T.wrap(T.text(dt, 12, "dim"), IW) dt.how:SetPoint("TOPLEFT", dt.desc, "BOTTOMLEFT", 0, -6)
  dt.counts = T.wrap(T.text(dt, 11.5, "dim"), IW) dt.counts:SetPoint("TOPLEFT", dt.how, "BOTTOMLEFT", 0, -6)
  dt.you = T.wrap(T.text(dt, 12, "ink"), IW) dt.you:SetPoint("TOPLEFT", dt.counts, "BOTTOMLEFT", 0, -10)
  dt.eh = T.text(dt, 13.5, "gold") dt.eh:SetPoint("TOPLEFT", dt.you, "BOTTOMLEFT", 0, -12)
  dt.scroll = T.scroll(dt)
  dt.scroll:SetPoint("TOPLEFT", dt.eh, "BOTTOMLEFT", 0, -6)
  dt.scroll:SetPoint("BOTTOMRIGHT", dt, "BOTTOMRIGHT", -8, 10)
  dt.rows = {}
  dt.empty = T.text(dt, 12, "dim") dt.empty:SetPoint("TOPLEFT", 12, -14)

  local function personRow(n)
    local r = dt.rows[n]
    if r then return r end
    r = CreateFrame("Button", nil, dt.scroll.child)
    r:SetHeight(34)
    r.hl = T.hover(r, 0.05)
    r.who = T.who(r, 16) r.who:SetPoint("TOPLEFT", 0, -2)
    r.v = T.text(r, 11.5, "ink", "RIGHT") r.v:SetPoint("TOPRIGHT", -4, -3)
    r.bar = T.bar(r, 5, "gold") r.bar:SetPoint("BOTTOMLEFT", 0, 6) r.bar:SetPoint("BOTTOMRIGHT", -4, 6)
    r:SetScript("OnClick", function(self) if self.name then UI.selectTab("trophies") UI.showProfile(self.name) end end)
    dt.rows[n] = r
    return r
  end

  function page:Detail(t)
    local parts = { dt.title, dt.kind, dt.desc, dt.how, dt.counts, dt.you, dt.eh, dt.scroll }
    for _, x in ipairs(parts) do x:SetShown(t ~= nil) end
    dt.empty:SetShown(t == nil)
    dt.empty:SetText(L("Click a trophy to see more."))
    if not t then return end
    local who = UI.profileName()
    local st = Tr.state(t, who)
    local set = Tr.SETS[t.set]
    dt.title:SetText(L(t.title))
    T.setColor(dt.title, st.have and "gold" or "ink")
    dt.kind:SetText(L(set and set.name or "") .. "  ·  " .. groupName(t))
    dt.desc:SetText(L(t.desc))
    dt.how:SetText(L(t.how))
    dt.counts:SetText(Tr.countsText(t))
    local you = Tr.missing(t, who)
    if st.earned then you = earnedText(st.earned) .. (Tr.kind(t) == "cup" and not st.done and ("\n" .. you) or "") end
    dt.you:SetText((who == Core.me() and "" or (T.classText(who, UI.classOf(who)) .. ": ")) .. you)
    dt.eh:SetText(L("Everyone"))
    -- every person, best first
    local cup = Tr.kind(t) == "cup"
    local holder = cup and Tr.holder(t) or nil
    local rows, top = {}, 0
    for _, p in ipairs(Stats.people()) do
      local s = Tr.state(t, p, holder)
      rows[#rows + 1] = { who = p, s = s }
      if (s.cur or 0) > top then top = s.cur end
    end
    table.sort(rows, function(a, b)
      if (a.s.cur or 0) ~= (b.s.cur or 0) then return (a.s.cur or 0) > (b.s.cur or 0) end
      return a.who < b.who
    end)
    local child = dt.scroll.child
    for i, it in ipairs(rows) do
      local r = personRow(i)
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -(i - 1) * 36)
      r:SetPoint("RIGHT", child, "RIGHT", -6, 0)
      r.name = it.who
      r.who:Set(it.who, UI.classOf(it.who))
      local s = it.s
      local v
      if cup then
        v = Tr.fmt(t, s.cur)
        if s.done then v = T.color(L("Holds it"), "gold") .. "  " .. v
        elseif s.earned or s.held then v = T.color(L("held before"), "dim") .. "  " .. v end
        r.bar:Set(top > 0 and (s.cur or 0) / top or 0, s.done and "gold" or "barOff")
      else
        v = L("%s of %s", Tr.fmt(t, s.cur), Tr.fmt(t, s.goal))
        if s.earned or s.done then v = T.color(s.earned and earnedText(s.earned) or L("Done"), "gold") end
        r.bar:Set((s.cur or 0) / math.max(1, s.goal or 1), (s.earned or s.done) and "gold" or "barOff")
      end
      r.v:SetText(v)
      r:Show()
    end
    for i = #rows + 1, #dt.rows do dt.rows[i]:Hide() end
    child:SetHeight(math.max(1, #rows * 36))
    dt.scroll:Update()
  end

  function page:Refresh()
    local who = UI.profileName()
    local w = UI.pageWidth() - 28 - DETAIL_W - 12
    self.title:SetText(L("Trophies"))
    self.desc:SetText(L("A collection to gather. New ones come with new versions. Click a trophy to see everyone."))
    local labels = { L("All") }
    for _, s in ipairs(Tr.SETS) do labels[#labels + 1] = L(s.name) end
    self.seg:SetLabels(labels)
    self.seg:Set(self.set)
    self.seg:ClearAllPoints() self.seg:SetPoint("TOPRIGHT", self, "TOPRIGHT", -14, -14)

    local cnt = Tr.count(who)
    top.t:SetText((who == Core.me() and L("Your collection") or L("%s's collection", who)) .. ":  "
      .. L("%d of %d", cnt.have, cnt.total))
    top.bar:Set(cnt.have / math.max(1, cnt.total))
    local per = {}
    for _, s in ipairs(Tr.SETS) do
      local c = cnt.sets[s.n] or { have = 0, total = 0 }
      per[#per + 1] = L(s.name) .. " (" .. L("%d of %d", c.have, c.total) .. ")"
    end
    top.sets:SetText(table.concat(per, "   "))

    -- cards, set by set
    local cols = math.max(1, math.floor((w + GAP) / (250 + GAP)))
    local cw = (w - 6 - (cols - 1) * GAP) / cols
    local child = self.list.child
    local y, n, h = 0, 0, 0
    local shown = {}
    for _, s in ipairs(Tr.SETS) do
      if self.set == 1 or self.set == s.n + 1 then
        h = h + 1
        local hd = self.heads[h]
        if not hd then
          hd = CreateFrame("Frame", nil, child)
          hd:SetHeight(22)
          hd.t = T.text(hd, 13.5, "gold") hd.t:SetPoint("LEFT", 0, 0)
          hd.d = T.text(hd, 11.5, "dim") hd.d:SetPoint("LEFT", hd.t, "RIGHT", 10, 0)
          self.heads[h] = hd
        end
        hd:ClearAllPoints()
        hd:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
        hd:SetPoint("RIGHT", child, "RIGHT", -6, 0)
        local c = cnt.sets[s.n] or { have = 0, total = 0 }
        hd.t:SetText(L(s.name))
        hd.d:SetText(L(s.sub) .. "  ·  " .. L("%d of %d", c.have, c.total))
        hd:Show()
        y = y + 26
        local i = 0
        for _, t in ipairs(Tr.LIST) do
          if t.set == s.n then
            n, i = n + 1, i + 1
            local c2 = card(n)
            local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
            c2:ClearAllPoints()
            c2:SetPoint("TOPLEFT", child, "TOPLEFT", col * (cw + GAP), -(y + row * (CARD_H + GAP)))
            c2:SetWidth(cw)
            c2.trophy = t
            local st = Tr.state(t, who)
            c2.t:SetText(L(t.title))
            T.setColor(c2.t, st.have and "gold" or "ink")
            c2.d:SetText(L(t.desc))
            c2.x:SetText(statusOf(t, st))
            local c = T.C(st.have and "gold" or "dim")
            c2.icon:SetVertexColor(c[1], c[2], c[3], 1)
            c2.icon:SetTexture(T.MEDIA .. (Tr.kind(t) == "cup" and "ring" or "diamond"))
            if Tr.kind(t) == "goal" and not st.have then
              c2.bar:Set(st.cur / math.max(1, st.goal), "gold") c2.bar:Show()
            else c2.bar:Hide() end
            c2.new:SetShown(Tr.isNew(t))
            T.setBorder(c2, self.sel == t.id and "gold" or (st.have and "edge" or "line"))
            c2:SetAlpha(st.have and 1 or 0.85)
            c2:Show()
            shown[#shown + 1] = t
          end
        end
        y = y + math.ceil(i / cols) * (CARD_H + GAP) + 8
      end
    end
    for i = n + 1, #self.cards do self.cards[i]:Hide() end
    for i = h + 1, #self.heads do self.heads[i]:Hide() end
    child:SetHeight(math.max(1, y))
    self.list:Update()
    local inView = false
    for _, t in ipairs(shown) do if t.id == self.sel then inView = true end end
    if not inView then self.sel = shown[1] and shown[1].id end
    self:Detail(self.sel and Tr.BY_ID[self.sel])
  end

  -- once you have seen the new trophies, they are no longer new
  page:SetScript("OnHide", function() Tr.markSeen() UI.refreshTabs() end)
  return page
end
