-- DSD: Deal Some Death - the Map tab: Kalimdor and the Eastern Kingdoms on small hexagons (the honeycomb), each zone
-- coloured by how you do there, or by which friend holds it. Click a zone to open its own map with a mark where
-- each fight was.
--
-- How it looks and works follows Grudgekeeper's War Map (v1.18.0, by vebjorn, MIT licence), as the owner asked: the
-- honeycomb and the zones' paintings (Media\Map\zone_*.tga, Grudgekeeper's warmap_* atlases, its paintings are
-- AI-generated), the zone data (DSD_HexData.lua, DSD_ZoneArt.lua) and the way a zone's own map is put together from
-- the game's files (mapSquares below, after Grudgekeeper's MapSquares). The drawing code here is DSD's own.
--   Me: a zone is won (gold) when your kills and assists there outnumber your deaths, lost (red) when your deaths do,
--       even (brown) otherwise; the number is your K/D there (kills / deaths), green, yellow or red.
--   Friends: the friend with the most kills and assists holds the zone, in the colour they picked; a tie is grey.
local ADDON, DSD = ...
local Core, Stats, T = DSD.Core, DSD.Stats, DSD.Theme
local L = function(...) return DSD.L(...) end

local Map = {}
DSD.Map = Map

local MAPDIR = "Interface\\AddOns\\DSD\\Media\\Map\\"
local S3 = math.sqrt(3)

-- the colours friends can pick for the map (Settings > Map and points, Friends > Change colour)
DSD.MAP_COLORS = {
  { 1.00, 0.82, 0.00 }, { 1.00, 0.54, 0.76 }, { 0.50, 0.83, 0.42 }, { 0.31, 0.75, 1.00 }, { 0.75, 0.55, 1.00 },
  { 1.00, 0.54, 0.24 },
}
local TIED = { 0.60, 0.60, 0.60 }
local OUT = { win = { 1.00, 0.82, 0.00 }, even = { 0.66, 0.49, 0.29 }, lose = { 1.00, 0.29, 0.22 } }
local WASH = { win = { 0.79, 0.60, 0.13, 0.13 }, even = { 0.42, 0.29, 0.16, 0.45 }, lose = { 0.75, 0.09, 0.06, 0.42 } }
Map.OUT = OUT

-- a person's map colour: yours from the settings, a friend's from what they sent; else one by their place in the list
function Map.colorOf(who)
  local n
  if who == Core.me() or Core.isOwn(who) then n = Core.S().mapColor
  else n = (DSDDB.chars[who] or {}).color end
  n = tonumber(n)
  if not n or not DSD.MAP_COLORS[n] then
    local people = Stats.people()
    for i, p in ipairs(people) do if p == who then n = ((i - 1) % #DSD.MAP_COLORS) + 1 break end end
  end
  return DSD.MAP_COLORS[n or 1]
end

local function rgb(c, a) return c[1], c[2], c[3], a or c[4] or 1 end

----------------------------------------------------------------------------------------------------
-- A zone's own map, as the game draws it: its first layer's squares and every explored piece over them
-- (DSD_ZoneArt.lua). After Grudgekeeper's MapSquares (UI/WarMap.lua), MIT.
----------------------------------------------------------------------------------------------------

local TILE = 256
local function pow2(p) local f = 16 while f < p do f = f * 2 end return f end

local function mapSquares(id)
  if not (C_Map and C_Map.GetMapArtLayers and C_Map.GetMapArtLayerTextures) then return nil end
  local ok, layers = pcall(C_Map.GetMapArtLayers, id)
  local Lr = ok and type(layers) == "table" and layers[1]
  local ok2, files = pcall(C_Map.GetMapArtLayerTextures, id, 1)
  if not (type(Lr) == "table" and (Lr.layerWidth or 0) > 0 and (Lr.layerHeight or 0) > 0 and (Lr.tileWidth or 0) > 0
    and (Lr.tileHeight or 0) > 0 and ok2 and type(files) == "table" and #files > 0) then
    return nil
  end
  local lw, lh, out = Lr.layerWidth, Lr.layerHeight, {}
  local function add(file, x, y, w, h, u, v, sub)
    local cw, ch = math.min(w, lw - x), math.min(h, lh - y)
    if cw > 0 and ch > 0 then out[#out + 1] = { file, x, y, cw, ch, u * cw / w, v * ch / h, sub } end
  end
  local tw, th = Lr.tileWidth, Lr.tileHeight
  local cols = math.ceil(lw / tw)
  for i, file in ipairs(files) do add(file, ((i - 1) % cols) * tw, math.floor((i - 1) / cols) * th, tw, th, 1, 1, 0) end
  for _, p in ipairs(DSD.ZoneArt and DSD.ZoneArt[id] or {}) do
    local x, y, w, h = p[1], p[2], p[3], p[4]
    local nw, nh = math.ceil(w / TILE), math.ceil(h / TILE)
    for j = 1, nh do
      local ph = j < nh and TILE or h - TILE * (nh - 1)
      local fh = j < nh and TILE or pow2(ph)
      for k = 1, nw do
        local pw = k < nw and TILE or w - TILE * (nw - 1)
        local fw = k < nw and TILE or pow2(pw)
        local file = p[4 + (j - 1) * nw + k]
        if file then add(file, x + TILE * (k - 1), y + TILE * (j - 1), pw, ph, pw / fw, ph / fh, 1) end
      end
    end
  end
  return lw, lh, out
end

----------------------------------------------------------------------------------------------------
-- The page
----------------------------------------------------------------------------------------------------

local SORTS = { { "fights", "Most fights" }, { "best", "Best K/D" }, { "worst", "Worst K/D" } }
local PERIOD_LABELS = { "Today", "Week", "Month", "All time" }

function Map.build(page, UI)
  local P = { view = Core.S().mapView == "friends" and 2 or 1, period = 4, sort = 1, zone = nil, hov = nil }
  page.state = P

  page.title, page.desc = T.heading(page)
  page.title:SetPoint("TOPLEFT", 14, -12)
  page.periodSeg = T.seg(page, PERIOD_LABELS, function(i) P.period = i page:Refresh() end)
  page.periodSeg:SetPoint("TOPRIGHT", page, "TOPRIGHT", -14, -14)
  page.periodSeg:Set(4)
  page.viewSeg = T.seg(page, { "Me", "Friends" }, function(i) P.view = i page:Refresh() end)
  page.viewSeg:SetPoint("RIGHT", page.periodSeg, "LEFT", -8, 0)
  page.viewSeg:Set(P.view)
  T.tip(page.viewSeg.buttons[1], function() return L("Me"), L("Where you win and where you lose.") end)
  T.tip(page.viewSeg.buttons[2], function() return L("Friends"), L("Most kills and assists holds the zone.") end)

  -- the map box
  local box = CreateFrame("Frame", nil, page)
  page.box = box
  box:SetPoint("TOPLEFT", page, "TOPLEFT", 14, -54)
  box:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -232, 12)
  box.bg = box:CreateTexture(nil, "BACKGROUND")
  box.bg:SetAllPoints()
  box.bg:SetColorTexture(0.105, 0.125, 0.155, 1)
  T.border(box, "line")
  box:SetClipsChildren(true)

  local hex = CreateFrame("Frame", nil, box)
  hex:SetAllPoints()
  page.hex = hex
  local zoneLayer = CreateFrame("Frame", nil, box)
  zoneLayer:SetAllPoints()
  zoneLayer:Hide()
  page.zoneLayer = zoneLayer

  -- the zones' pieces, built once
  local H = DSD.Hex
  local cells = {}
  page.cells = cells
  local function atlasCoords(t, a) t:SetTexCoord(a[1] / H.w, (a[1] + a[3]) / H.w, a[2] / H.h, (a[2] + a[4]) / H.h) end
  for _, z in ipairs(H.zones) do
    local c = { id = z[1], name = z[2], x = z[4], y = z[5], box = { z[7], z[8], z[9], z[10] },
      atlas = { z[11], z[12], z[13], z[14] }, cells = z[15], small = z[20] }
    local function tx(file, layer, sub)
      local t = hex:CreateTexture(nil, layer, nil, sub)
      t:SetTexture(MAPDIR .. file)
      atlasCoords(t, c.atlas)
      return t
    end
    c.shadow = tx("zone_shadow", "BORDER", 0)
    c.art = tx("zone_art", "ARTWORK", 0)
    c.veil = tx("zone_fill", "ARTWORK", 2)
    c.wash = tx("zone_fill", "ARTWORK", 3)
    c.rim = tx("zone_rim", "OVERLAY", 0)
    c.glow = tx("zone_rim", "OVERLAY", 1)
    c.num = hex:CreateFontString(nil, "OVERLAY")
    c.num:SetDrawLayer("OVERLAY", 7)
    cells[#cells + 1] = c
  end
  -- the honeycomb's bounds, and the scale that fits it in the box
  local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
  for _, c in ipairs(cells) do
    for i = 1, #c.cells, 2 do
      x0, y0 = math.min(x0, c.cells[i] - H.r), math.min(y0, c.cells[i + 1] - H.r * S3 / 2)
      x1, y1 = math.max(x1, c.cells[i] + H.r), math.max(y1, c.cells[i + 1] + H.r * S3 / 2)
    end
  end
  local cam = { k = 0.4, ox = 0, oy = 0 }
  page.cam = cam
  local function fit()
    local W, Hh = box:GetWidth() or 480, box:GetHeight() or 350
    if W < 10 then W, Hh = 480, 350 end
    cam.k = math.min(W / (x1 - x0), Hh / (y1 - y0)) * 0.96
    cam.ox = (W - (x1 - x0) * cam.k) / 2 - x0 * cam.k
    cam.oy = (Hh - (y1 - y0) * cam.k) / 2 - y0 * cam.k
    cam.W, cam.H = W, Hh
  end
  local function place(t, x, y, w, h)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", hex, "TOPLEFT", cam.ox + x * cam.k, -(cam.oy + y * cam.k))
    t:SetSize(math.max(0.1, w * cam.k), math.max(0.1, h * cam.k))
  end

  -- the legend between the continents
  local legend = CreateFrame("Frame", nil, hex)
  legend:SetSize(120, 80)
  legend.rows = {}
  for i = 1, 7 do
    local sw = legend:CreateTexture(nil, "OVERLAY")
    sw:SetSize(10, 10)
    sw:SetPoint("TOPLEFT", legend, "TOPLEFT", 0, -(i - 1) * 15)
    local tx = T.text(legend, 11.5, "ink")
    tx:SetPoint("LEFT", sw, "RIGHT", 6, 0)
    legend.rows[i] = { sw = sw, tx = tx }
  end
  T.tip(legend, function() return L("Colour and number"), L("The colour compares kills and assists with deaths. The number is kills divided by deaths, without assists.") end)
  page.legend = legend

  -- the side: zone list, or the opened zone
  local side = CreateFrame("Frame", nil, page)
  side:SetPoint("TOPLEFT", box, "TOPRIGHT", 12, 0)
  side:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -14, 12)
  page.side = side
  side.head = T.text(side, 13.5, "gold")
  side.head:SetPoint("TOPLEFT", 0, -2)
  side.sort = T.dropdown(side, 112, {}, function(i) P.sort = i page:Refresh() end)
  side.sort:SetPoint("TOPRIGHT", side, "TOPRIGHT", 0, 0)
  side.scroll = T.scroll(side)
  side.scroll:SetPoint("TOPLEFT", side, "TOPLEFT", 0, -28)
  side.scroll:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", 0, 70)
  side.rows = {}
  -- the challenge card
  side.card = T.box(side, "card", nil)
  side.card:SetPoint("BOTTOMLEFT") side.card:SetPoint("BOTTOMRIGHT")
  side.card:SetHeight(64)
  T.border(side.card, { 0.72, 0.27, 0.24, 1 })
  side.card.h = T.text(side.card, 13, "gold")
  side.card.h:SetPoint("TOPLEFT", 10, -7)
  side.card.l1 = T.text(side.card, 12, "ink")
  side.card.l1:SetPoint("TOPLEFT", side.card.h, "BOTTOMLEFT", 0, -3)
  side.card.l1:SetPoint("RIGHT", -8, 0)
  side.card.l2 = T.text(side.card, 11.5, "dim")
  side.card.l2:SetPoint("TOPLEFT", side.card.l1, "BOTTOMLEFT", 0, -2)
  side.card.bar = T.bar(side.card, 5, "gold")
  side.card.bar:SetPoint("BOTTOMLEFT", 10, 7) side.card.bar:SetPoint("BOTTOMRIGHT", -10, 7)
  T.tip(side.card, function() return L("Win back a zone"), L("You die more than you kill here. Reach the goal without dying and the zone is liberated.") end)
  -- the opened zone
  side.zone = CreateFrame("Frame", nil, side)
  side.zone:SetAllPoints()
  side.zone:Hide()
  local zv = side.zone
  zv.name = T.text(zv, 16, "gold")
  zv.name:SetPoint("TOPLEFT", 0, -2)
  zv.name:SetPoint("RIGHT", 0, 0)
  zv.desc = T.text(zv, 11.5, "dim")
  zv.desc:SetPoint("TOPLEFT", zv.name, "BOTTOMLEFT", 0, -3)
  zv.lines = {}
  for i, k in ipairs({ "kill", "assist", "death" }) do
    local mk = T.mark(zv, 11)
    mk:SetPoint("TOPLEFT", zv, "TOPLEFT", 0, -44 - (i - 1) * 19)
    mk:Kind(k)
    local lab = T.text(zv, 12.5, "dim")
    lab:SetPoint("LEFT", mk, "RIGHT", 6, 0)
    local val = T.text(zv, 12.5, k == "kill" and "up" or k == "assist" and "mid" or "dn", "RIGHT")
    val:SetPoint("RIGHT", zv, "RIGHT", 0, 0)
    val:SetPoint("TOP", mk, "TOP", 0, 1)
    zv.lines[i] = { lab = lab, val = val }
  end
  zv.sep = zv:CreateTexture(nil, "ARTWORK")
  zv.sep:SetHeight(1)
  zv.sep:SetPoint("TOPLEFT", zv, "TOPLEFT", 0, -102) zv.sep:SetPoint("TOPRIGHT", zv, "TOPRIGHT", 0, -102)
  T.paint(function() T.solid(zv.sep, "line") end)
  zv.kdl = T.text(zv, 12.5, "dim")
  zv.kdl:SetPoint("TOPLEFT", zv, "TOPLEFT", 0, -110)
  zv.kd = T.text(zv, 12.5, "up", "RIGHT")
  zv.kd:SetPoint("TOPRIGHT", zv, "TOPRIGHT", 0, -110)
  zv.fh = T.text(zv, 13.5, "gold")
  zv.fh:SetPoint("TOPLEFT", zv, "TOPLEFT", 0, -142)
  zv.friends = T.table(zv, { { key = "who", kind = "who", width = 160 }, { key = "n", width = 44, justify = "RIGHT" } }, 22, { noHead = true })
  zv.friends:SetPoint("TOPLEFT", zv.fh, "BOTTOMLEFT", -8, -4)
  zv.friends:SetPoint("RIGHT", zv, "RIGHT", 0, 0)
  zv.back = T.button(zv, "", nil, 26, "btn")
  zv.back:SetPoint("BOTTOMLEFT") zv.back:SetPoint("BOTTOMRIGHT")
  zv.back.onClick = function() P.zone = nil page:Refresh() end

  ----------------------------------------------------------------------------------------------
  -- hover and click: the cell under the mouse
  ----------------------------------------------------------------------------------------------
  local hit = CreateFrame("Button", nil, box)
  hit:SetAllPoints()
  hit:SetFrameLevel(hex:GetFrameLevel() + 5)
  hit:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  page.hit = hit
  local function under()
    local x, y = GetCursorPosition()
    local s = box:GetEffectiveScale()
    local l, t = box:GetLeft(), box:GetTop()
    if not l or not t then return nil end
    local lx = (x / s - l - cam.ox) / cam.k
    local ly = (t - y / s - cam.oy) / cam.k
    local best, bd = nil, (H.r * 0.95) ^ 2
    for _, c in ipairs(cells) do
      for i = 1, #c.cells, 2 do
        local d = (c.cells[i] - lx) ^ 2 + (c.cells[i + 1] - ly) ^ 2
        if d < bd then best, bd = c, d end
      end
    end
    return best
  end
  page.under = under
  local function showTip(c)
    if not GameTooltip then return end
    GameTooltip:SetOwner(hit, "ANCHOR_CURSOR")
    GameTooltip:SetText(Stats.zoneName(c.id), 1, 0.82, 0)
    local line = c.tip or L("Nobody fought here yet.")
    GameTooltip:AddLine(line, 1, 1, 1, true)
    if c.tip2 then GameTooltip:AddLine(c.tip2, 0.8, 0.8, 0.8, true) end
    GameTooltip:Show()
  end
  hit:SetScript("OnUpdate", function()
    if P.zone or not hit:IsMouseOver() then return end
    local c = under()
    if c ~= page.hovered then
      if page.hovered then page.hovered.glow:Hide() end
      page.hovered = c
      if c then c.glow:Show() showTip(c) elseif GameTooltip then GameTooltip:Hide() end
    end
  end)
  hit:SetScript("OnLeave", function()
    if page.hovered then page.hovered.glow:Hide() end
    page.hovered = nil
    if GameTooltip then GameTooltip:Hide() end
  end)
  hit:SetScript("OnClick", function(_, button)
    if page.picker then page.picker:Hide() end
    if button == "RightButton" then if P.zone then P.zone = nil page:Refresh() end return end
    if P.zone then return end
    local c = under()
    if c then P.zone = c.id page:Refresh() end
  end)

  ----------------------------------------------------------------------------------------------
  -- the opened zone: its own map and the marks
  ----------------------------------------------------------------------------------------------
  local tiles, marks = {}, {}
  -- the marks sit on their own layer over the hover frame, so each one can be hovered and clicked
  local markLayer = CreateFrame("Frame", nil, box)
  markLayer:SetAllPoints()
  markLayer:SetFrameLevel(hit:GetFrameLevel() + 10)
  page.markLayer = markLayer
  page.marks = marks

  -- a fight in one line, for the tooltip and the picker
  local function fightLine(r)
    local who = T.classText(r.who or "?", (DSDDB.chars[r.who] or {}).class)
    local foe = T.classText(r.foe or "?", r.fc)
    if r.who == Core.me() then
      if r.kind == "K" then return L("You killed %s", foe) elseif r.kind == "A" then return L("You helped kill %s", foe) end
      return L("You died to %s", foe)
    end
    if r.kind == "K" then return L("%s killed %s", who, foe)
    elseif r.kind == "A" then return L("%s helped kill %s", who, foe) end
    return L("%s died to %s", who, foe)
  end
  Map.fightLine = fightLine
  local function fightDetail(r)
    local parts = {}
    if r.fl or r.fc then
      parts[#parts + 1] = (r.fl and L("Level %s", r.fl > 0 and r.fl or "??") .. " " or "") .. T.className(r.fc)
    end
    parts[#parts + 1] = DSD.UI.ago(r.t)
    if r.kind == "K" then
      local info = Stats.info(r)
      if info.pts then parts[#parts + 1] = L("Points: %s", Stats.ptsText(info.pts)) end
    end
    local out = table.concat(parts, "  ·  ")
    local with = {}
    for _, a in ipairs(r.allies or {}) do with[#with + 1] = a end
    if #with > 0 then out = out .. "\n" .. L("With %s", table.concat(with, ", ")) end
    if r.kind == "A" and r.by then out = out .. "\n" .. L("Killed by %s", r.by) end
    return out
  end
  Map.fightDetail = fightDetail

  -- several fights on one spot: a small list to pick one
  local picker = T.box(box, "head", "btnE", "Frame")
  page.picker = picker
  picker:SetFrameLevel(markLayer:GetFrameLevel() + 20)
  picker:SetWidth(300)
  picker:Hide()
  picker.h = T.text(picker, 12, "gold") picker.h:SetPoint("TOPLEFT", 8, -6)
  picker.rows = {}
  function picker:Open(mk)
    local recs = mk.recs
    self.zone = P.zone
    self.h:SetText(L("%d fights here. Pick one:", #recs))
    for i, r in ipairs(recs) do
      if i > 10 then break end
      local b = self.rows[i]
      if not b then
        b = CreateFrame("Button", nil, self)
        b:SetHeight(20)
        b.hl = T.hover(b, 0.1)
        b.t = T.text(b, 11.5, "ink") b.t:SetPoint("LEFT", 6, 0) b.t:SetPoint("RIGHT", -6, 0)
        b:SetScript("OnClick", function(self2) picker:Hide() DSD.UI.openFight(self2.rec) end)
        self.rows[i] = b
      end
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", self, "TOPLEFT", 2, -24 - (i - 1) * 20)
      b:SetPoint("RIGHT", self, "RIGHT", -2, 0)
      b.rec = r
      b.t:SetText(fightLine(r) .. T.color("  " .. DSD.UI.ago(r.t), "dim"))
      b:Show()
    end
    local n = math.min(10, #recs)
    for i = n + 1, #self.rows do self.rows[i]:Hide() end
    self:SetHeight(28 + n * 20)
    self:ClearAllPoints()
    -- open towards the middle of the map
    local x = mk.px or 0
    local y = mk.py or 0
    local W, Hh = box:GetWidth() or 480, box:GetHeight() or 350
    local px = (x > W / 2) and (x - 300 - 10) or (x + 10)
    local py = (y > Hh / 2) and (y - self:GetHeight() + 10) or (y - 10)
    self:SetPoint("TOPLEFT", box, "TOPLEFT", math.max(2, px), -math.max(2, py))
    self:Show()
  end

  local function markTip(mk)
    if not GameTooltip then return end
    GameTooltip:SetOwner(mk, "ANCHOR_RIGHT")
    local recs = mk.recs
    if #recs == 1 then
      local r = recs[1]
      GameTooltip:SetText(L(r.kind == "K" and "Kill" or r.kind == "A" and "Assist" or "Death"), 1, 0.82, 0)
      GameTooltip:AddLine(fightLine(r), 1, 1, 1, true)
      GameTooltip:AddLine(fightDetail(r), 0.85, 0.85, 0.85, true)
      GameTooltip:AddLine(L("Click to open it in Fights."), 0.6, 0.6, 0.6, true)
    else
      GameTooltip:SetText(L("%d fights here", #recs), 1, 0.82, 0)
      for i, r in ipairs(recs) do
        if i > 6 then GameTooltip:AddLine(L("and %d more", #recs - 6), 0.7, 0.7, 0.7) break end
        GameTooltip:AddLine(fightLine(r), 1, 1, 1, true)
        GameTooltip:AddLine("   " .. fightDetail(r):gsub("\n", "  ·  "), 0.75, 0.75, 0.75, true)
      end
      GameTooltip:AddLine(L("Click to pick one."), 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
  end

  local function newMark()
    local mk = CreateFrame("Button", nil, markLayer)
    mk:SetSize(16, 16)
    mk:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mk.tex = T.mark(mk, 11)
    mk.tex:SetPoint("CENTER", 0, 0)
    mk.tex:SetDrawLayer("OVERLAY", 2)
    mk.more = T.text(mk, 9, "white", "CENTER")
    mk.more:SetPoint("BOTTOMLEFT", mk, "TOPRIGHT", -6, -6)
    mk:SetScript("OnEnter", function(self)
      self.tex:SetSize(15, 15)
      self:SetFrameLevel(markLayer:GetFrameLevel() + 5)
      markTip(self)
    end)
    mk:SetScript("OnLeave", function(self)
      self.tex:SetSize(11, 11)
      self:SetFrameLevel(markLayer:GetFrameLevel() + 1)
      if GameTooltip then GameTooltip:Hide() end
    end)
    mk:SetScript("OnClick", function(self, button)
      if GameTooltip then GameTooltip:Hide() end
      if button == "RightButton" then picker:Hide() P.zone = nil page:Refresh() return end
      if #self.recs == 1 then picker:Hide() DSD.UI.openFight(self.recs[1]) else picker:Open(self) end
    end)
    return mk
  end

  local function zoneMap(id, list)
    local W, Hh = box:GetWidth() or 480, box:GetHeight() or 350
    local lw, lh, squares = mapSquares(id)
    for _, t in ipairs(tiles) do t:Hide() end
    local k, ox, oy
    local useArt = not lw
    if useArt then
      -- no map from the game: the zone's painting, fitted
      local c
      for _, x in ipairs(cells) do if x.id == id then c = x end end
      lw, lh = c and c.box[3] or 100, c and c.box[4] or 100
      local t = tiles[1] or zoneLayer:CreateTexture(nil, "ARTWORK")
      tiles[1] = t
      t:SetTexture(MAPDIR .. "zone_art")
      if c then atlasCoords(t, c.atlas) end
      squares = { { t = t, x = 0, y = 0, w = lw, h = lh } }
    end
    k = math.min(W / lw, Hh / lh) * 0.97
    ox, oy = (W - lw * k) / 2, (Hh - lh * k) / 2
    if not useArt then
      for n, q in ipairs(squares) do
        local t = tiles[n] or zoneLayer:CreateTexture(nil, "ARTWORK")
        tiles[n] = t
        t:SetDrawLayer("ARTWORK", q[8])
        t:SetTexture(q[1])
        t:SetTexCoord(0, q[6], 0, q[7])
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", zoneLayer, "TOPLEFT", ox + q[2] * k, -(oy + q[3] * k))
        t:SetSize(q[4] * k, q[5] * k)
        t:Show()
      end
    else
      local t = squares[1].t
      t:ClearAllPoints()
      t:SetPoint("TOPLEFT", zoneLayer, "TOPLEFT", ox, -oy)
      t:SetSize(lw * k, lh * k)
      t:Show()
    end
    -- the marks: where each fight was (a fight from before 4.0.0, or indoors, has no spot). Fights closer than a
    -- few pixels share one mark: its tooltip lists them all and a click lets you pick one.
    for _, m in ipairs(marks) do m:Hide() end
    if picker.zone ~= id then picker:Hide() end     -- a refresh (a friend's fight came in) keeps it open
    local n = 0
    local rect = {}
    local spots = {}
    for _, r in ipairs(list) do
      local x, y
      if type(r.m) == "number" and type(r.x) == "number" and type(r.y) == "number" then
        x, y = r.x / 1000, r.y / 1000
        if r.m ~= id then
          local rc = rect[r.m]
          if rc == nil then
            rc = false
            if C_Map and C_Map.GetMapRectOnMap then
              local ok, minX, maxX, minY, maxY = pcall(C_Map.GetMapRectOnMap, r.m, id)
              if ok and type(minX) == "number" and maxX and maxX > minX and maxY > minY then rc = { minX, maxX, minY, maxY } end
            end
            rect[r.m] = rc
          end
          if rc then x, y = rc[1] + x * (rc[2] - rc[1]), rc[3] + y * (rc[4] - rc[3]) else x = nil end
        end
      end
      if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
        local px, py = ox + x * lw * k, oy + y * lh * k
        local spot
        for _, sp in ipairs(spots) do
          if (sp.px - px) ^ 2 + (sp.py - py) ^ 2 <= 36 then spot = sp break end
        end
        if spot then spot.recs[#spot.recs + 1] = r
        else spots[#spots + 1] = { px = px, py = py, recs = { r } } end
      end
    end
    for _, sp in ipairs(spots) do
      table.sort(sp.recs, function(a, b) return (a.t or 0) > (b.t or 0) end)
      n = n + 1
      local mk = marks[n] or newMark()
      marks[n] = mk
      mk.recs, mk.px, mk.py = sp.recs, sp.px, sp.py
      local r = sp.recs[1]
      mk.tex:Kind(r.kind == "K" and "kill" or r.kind == "A" and "assist" or "death")
      mk.tex:SetSize(11, 11)
      mk.more:SetText(#sp.recs > 1 and tostring(#sp.recs) or "")
      mk:SetFrameLevel(markLayer:GetFrameLevel() + 1)
      mk:ClearAllPoints()
      mk:SetPoint("CENTER", markLayer, "TOPLEFT", sp.px, -sp.py)
      mk:Show()
    end
    return n
  end

  ----------------------------------------------------------------------------------------------
  -- Refresh
  ----------------------------------------------------------------------------------------------
  function page:Refresh()
    fit()
    local period = Stats.PERIODS[P.period]
    local me = Core.me()
    local friendsView = P.view == 2
    self.title:SetText(L("Map"))
    self.desc:SetText(friendsView and L("Most kills and assists holds the zone.")
      or P.zone and L("Right-click or the button on the right goes back.") or L("Where you win and where you lose. Click a zone."))
    self.periodSeg:SetLabels({ L("Today"), L("Week"), L("Month"), L("All time") })
    self.periodSeg:Set(P.period)
    self.viewSeg:SetLabels({ L("Me"), L("Friends") })
    self.viewSeg:Set(P.view)
    self.periodSeg:ClearAllPoints()
    self.periodSeg:SetPoint("TOPRIGHT", self, "TOPRIGHT", -14, -14)

    local mine = Stats.zones(me, period)
    local holders = Stats.holders(period)
    local opened = P.zone
    hex:SetShown(not opened)
    zoneLayer:SetShown(opened ~= nil)
    markLayer:SetShown(opened ~= nil)
    if not opened then picker:Hide() end
    legend:SetShown(not opened)

    -- the honeycomb
    for _, c in ipairs(cells) do
      local z, h = mine[c.id], holders[c.id]
      place(c.shadow, c.box[1], c.box[2] + 2, c.box[3], c.box[4])
      c.shadow:SetAlpha(0.45)
      place(c.art, c.box[1], c.box[2], c.box[3], c.box[4])
      place(c.veil, c.box[1], c.box[2], c.box[3], c.box[4])
      place(c.wash, c.box[1], c.box[2], c.box[3], c.box[4])
      place(c.rim, c.box[1], c.box[2], c.box[3], c.box[4])
      place(c.glow, c.box[1], c.box[2], c.box[3], c.box[4])
      c.glow:SetVertexColor(1, 1, 1, 0.95)
      c.glow:SetShown(page.hovered == c)
      c.tip, c.tip2 = nil, nil
      local fought, col, wash, veil
      if friendsView then
        if h then
          fought = true
          col = h.who and Map.colorOf(h.who) or TIED
          wash = { col[1], col[2], col[3], h.who and 0.3 or 0.45 }
          c.tip = h.who and L("Held by %s", h.who) or L("Contested: two friends are tied.")
          local parts = {}
          for who, n in pairs(h.by) do parts[#parts + 1] = { who = who, n = n } end
          table.sort(parts, function(a, b) return a.n > b.n end)
          local lines = {}
          for i = 1, math.min(4, #parts) do lines[#lines + 1] = parts[i].who .. ": " .. parts[i].n end
          c.tip2 = table.concat(lines, "\n")
        end
      elseif z and (z.k + z.a + z.d) > 0 then
        fought = true
        local o = Stats.outcome(z)
        col, wash = OUT[o], WASH[o]
        c.tip = L(o == "win" and "You win here" or o == "lose" and "You lose here" or "Even") .. ". "
          .. L("%d kills, %d assists, %d deaths", z.k, z.a, z.d)
        c.tip2 = L("Click to look closer.")
      end
      c.art:SetDesaturated(not fought)
      c.art:SetAlpha(1)
      c.veil:SetVertexColor(0.04, 0.05, 0.07, fought and 0 or 0.68)
      c.veil:SetShown(not fought)
      if wash then c.wash:SetVertexColor(rgb(wash)) c.wash:Show() else c.wash:Hide() end
      if col then c.rim:SetVertexColor(col[1], col[2], col[3], 1) else c.rim:SetVertexColor(0, 0, 0, 0.55) end
      -- the number: your K/D there, or who holds it
      local fs = math.max(8, math.floor(30 * cam.k + 0.5))
      if not c.num:SetFont(T.FONT, fs, "THICKOUTLINE") then c.num:SetFont(STANDARD_TEXT_FONT or T.FONT, fs, "THICKOUTLINE") end
      c.num:ClearAllPoints()
      c.num:SetPoint("CENTER", hex, "TOPLEFT", cam.ox + c.x * cam.k, -(cam.oy + c.y * cam.k))
      if friendsView and h then
        c.num:SetText(h.who and Core.firstName(h.who) or L("Tied"))
        c.num:SetTextColor(1, 1, 1)
        c.num:Show()
      elseif not friendsView and fought then
        local v = z.k / math.max(1, z.d)
        c.num:SetText(string.format("%.2f", v))
        c.num:SetTextColor(T.rgb(T.kdKey(v)))
        c.num:Show()
      else
        c.num:Hide()
      end
    end

    -- the legend
    local rows = {}
    if friendsView then
      local seen = {}
      for _, h in pairs(holders) do if h.who then seen[h.who] = true end end
      for _, who in ipairs(Stats.people()) do if seen[who] then rows[#rows + 1] = { Map.colorOf(who), Core.firstName(who) } end end
      while #rows > 6 do table.remove(rows) end
      rows[#rows + 1] = { TIED, L("Tied") }
    else
      rows = { { OUT.win, L("You win") }, { OUT.even, L("Even") }, { OUT.lose, L("You lose") } }
      local s = Stats.summary(me, period)
      rows[#rows + 1] = { nil, T.color(Stats.kdText(s), T.kdKey(Stats.kd(s))) .. " " .. L("Your K/D") }
    end
    for i, r in ipairs(legend.rows) do
      local x = rows[i]
      if x then
        if x[1] then r.sw:SetColorTexture(x[1][1], x[1][2], x[1][3], 1) r.sw:Show() else r.sw:Hide() end
        r.tx:ClearAllPoints()
        if x[1] then r.tx:SetPoint("LEFT", r.sw, "RIGHT", 6, 0) else r.tx:SetPoint("LEFT", r.sw, "LEFT", 0, -4) end
        r.tx:SetText(x[2])
        r.tx:Show()
      else r.sw:Hide() r.tx:Hide() end
    end
    legend:ClearAllPoints()
    legend:SetPoint("TOPLEFT", hex, "TOPLEFT", cam.ox + 760 * cam.k, -(cam.oy + 560 * cam.k))

    -- the side
    side.zone:SetShown(opened ~= nil)
    side.head:SetShown(not opened)
    side.scroll:SetShown(not opened)
    side.sort:SetShown(not opened and not friendsView)
    side.card:Hide()
    if opened then
      local z = mine[opened] or { k = 0, a = 0, d = 0, list = {} }
      if friendsView then
        -- Friends: everyone's fights in this zone, with their marks
        z = { k = 0, a = 0, d = 0, list = {} }
        for _, who in ipairs(Stats.people()) do
          local zz = Stats.zones(who, period)[opened]
          if zz then
            z.k, z.a, z.d = z.k + zz.k, z.a + zz.a, z.d + zz.d
            for _, r in ipairs(zz.list) do z.list[#z.list + 1] = r end
          end
        end
      end
      zv.name:SetText(Stats.zoneName(opened))
      zv.desc:SetText(L("Every mark is one fight."))
      zv.lines[1].lab:SetText(L("Kills")) zv.lines[1].val:SetText(z.k)
      zv.lines[2].lab:SetText(L("Assists")) zv.lines[2].val:SetText(z.a)
      zv.lines[3].lab:SetText(L("Deaths")) zv.lines[3].val:SetText(z.d)
      zv.kdl:SetText(L("K/D"))
      local v = z.k / math.max(1, z.d)
      zv.kd:SetText(string.format("%.2f", v))
      T.setColor(zv.kd, T.kdKey(v))
      zv.fh:SetText(L("Kills by friends here"))
      local data = {}
      for _, who in ipairs(Stats.people()) do
        local zz = Stats.zones(who, period)[opened]
        if zz and zz.k > 0 then
          data[#data + 1] = { cells = { who = { who, (DSDDB.chars[who] or {}).class }, n = zz.k }, sort = { n = zz.k } }
        end
      end
      table.sort(data, function(a, b) return a.cells.n > b.cells.n end)
      while #data > 6 do table.remove(data) end
      zv.friends:SetData(data)
      zv.back:SetLabel(L("Back to the world map"))
      zoneMap(opened, z.list)
    else
      side.head:SetText(L("Zones"))
      local opts = {}
      for i, s in ipairs(SORTS) do opts[i] = { s[1], L(s[2]) } end
      side.sort:SetOptions(opts)
      side.sort:Set(P.sort)
      local list = {}
      if friendsView then
        for id, h in pairs(holders) do list[#list + 1] = { id = id, n = h.n, h = h } end
        table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.id < b.id end)
      else
        for id, z in pairs(mine) do
          if z.k + z.a + z.d > 0 then list[#list + 1] = { id = id, z = z, n = z.k + z.a + z.d, kd = z.k / math.max(1, z.d) } end
        end
        local key = SORTS[P.sort][1]
        table.sort(list, function(a, b)
          if key == "best" and a.kd ~= b.kd then return a.kd > b.kd end
          if key == "worst" and a.kd ~= b.kd then return a.kd < b.kd end
          if a.n ~= b.n then return a.n > b.n end
          return a.id < b.id
        end)
      end
      local child = side.scroll.child
      for i, it in ipairs(list) do
        local r = side.rows[i]
        if not r then
          r = CreateFrame("Button", nil, child)
          r:SetHeight(22)
          r.dot = r:CreateTexture(nil, "ARTWORK")
          r.dot:SetTexture(T.MEDIA .. "diamond")
          r.dot:SetSize(10, 10)
          r.dot:SetPoint("LEFT", 4, 0)
          r.name = T.text(r, 12, "ink")
          r.name:SetPoint("LEFT", r.dot, "RIGHT", 7, 0)
          r.name:SetPoint("RIGHT", r, "RIGHT", -44, 0)
          r.val = T.text(r, 12, "ink", "RIGHT")
          r.val:SetPoint("RIGHT", -6, 0)
          r.hl = T.hover(r)
          r.hl:SetAllPoints()
          r.hl:SetColorTexture(1, 1, 1, 0.06)
          r.line = r:CreateTexture(nil, "BORDER")
          r.line:SetHeight(1) r.line:SetPoint("BOTTOMLEFT") r.line:SetPoint("BOTTOMRIGHT")
          r.line:SetColorTexture(1, 1, 1, 0.04)
          side.rows[i] = r
        end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -(i - 1) * 22)
        r:SetPoint("TOPRIGHT", child, "TOPRIGHT", -6, -(i - 1) * 22)
        r.name:SetText(Stats.zoneName(it.id))
        if friendsView then
          local col = it.h.who and Map.colorOf(it.h.who) or TIED
          r.dot:SetVertexColor(col[1], col[2], col[3], 1)
          r.val:SetText(it.h.who and Core.firstName(it.h.who) or L("Tied"))
          T.setColor(r.val, "dim")
        else
          local col = OUT[Stats.outcome(it.z)]
          r.dot:SetVertexColor(col[1], col[2], col[3], 1)
          r.val:SetText(string.format("%.2f", it.kd))
          T.setColor(r.val, T.kdKey(it.kd))
        end
        local id = it.id
        r:SetScript("OnClick", function() P.zone = id page:Refresh() end)
        r:Show()
      end
      for i = #list + 1, #side.rows do side.rows[i]:Hide() end
      child:SetHeight(math.max(1, #list * 22))
      side.scroll:Update()
      if #list == 0 then
        side.empty = side.empty or T.text(child, 12, "dim")
        side.empty:SetPoint("TOPLEFT", 4, -4)
        T.wrap(side.empty, 190)
        side.empty:SetText(L("No fights in this time yet."))
        side.empty:Show()
      elseif side.empty then side.empty:Hide() end
      -- a win-back challenge
      local ch = (not friendsView and Core.S().challenges) and Stats.challenges(me)[1]
      if ch then
        side.card.h:SetText(L("Challenge"))
        side.card.l1:SetText(L("Win back %s", Stats.zoneName(ch.zone)))
        side.card.l2:SetText(L("%d kills in a row without dying", ch.goal))
        side.card.bar:Set(ch.run / ch.goal)
        side.card:Show()
        side.scroll:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", 0, 72)
      else
        side.scroll:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", 0, 0)
      end
      side.scroll:Update()
    end
  end

  -- opened from elsewhere (Fights: Show on map)
  function page:OpenZone(id, period)
    P.zone = id
    if period then P.period = period end
    P.view = 1
  end

  box:SetScript("OnSizeChanged", function() if page:IsShown() then page:Refresh() end end)
  return page
end
