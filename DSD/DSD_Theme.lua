-- DSD: Deal Some Death - the look of the DSD window (4.0.0) and the small parts it is built from: text, buttons,
-- segment switches, toggles, sliders, drop-downs, input fields, class icons, bars, tables, scroll areas and tooltips.
-- Three looks from the agreed prototype: Modern (graphite and WoW gold, the default), Blizzard and Grudge. Every part
-- paints itself from the palette, so a change of look repaints the open window at once (T.repaint).
local ADDON, DSD = ...

local T = {}
DSD.Theme = T
local L = function(...) return DSD.L(...) end

T.MEDIA = "Interface\\AddOns\\DSD\\Media\\"
T.FONT = "Fonts\\FRIZQT__.TTF"
T.WHITE = "Interface\\Buttons\\WHITE8X8"

local function hex(h, a)
  return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, a or 1 }
end

T.LOOKS = {
  modern = { win = hex("17181b", 0.97), head = hex("101113"), card = hex("202226"), well = hex("121315"),
    hov = hex("2b2e34"), line = hex("33363c"), edge = hex("4c4a42"), ink = hex("f3efe6"), dim = hex("b5b0a4"),
    gold = hex("ffd100"), btn = hex("2b2e34"), btnE = hex("4b4f57"), go = hex("ffd100"), goI = hex("17130a"),
    sel = hex("3a3520") },
  blizzard = { win = hex("14110d", 0.96), head = hex("241c12"), card = hex("211a12"), well = hex("0d0b08"),
    hov = hex("33281a"), line = hex("4b3d25"), edge = hex("a98d52"), ink = hex("ffffff"), dim = hex("cfc6b2"),
    gold = hex("ffd100"), btn = hex("6b1410"), btnE = hex("a3532f"), go = hex("8f1a14"), goI = hex("ffd100"),
    sel = hex("4a3813") },
  grudge = { win = hex("170b09", 0.97), head = hex("2a0c0a"), card = hex("25110d"), well = hex("100605"),
    hov = hex("3b1812"), line = hex("4f2b1b"), edge = hex("99703a"), ink = hex("f3e6c8"), dim = hex("cbb58f"),
    gold = hex("ffc24d"), btn = hex("32160f"), btnE = hex("6b4626"), go = hex("a01812"), goI = hex("fff0d0"),
    sel = hex("541813") },
}
-- the same in every look
T.FIXED = { up = hex("6fdc6a"), mid = hex("ffd54a"), dn = hex("ff7d70"), black = hex("000000"),
  zebra = { 1, 1, 1, 0.045 }, shade = { 0, 0, 0, 0.55 }, xp = hex("a56bea"), toggleOn = hex("2c6b2b"),
  toggleOnE = hex("58a856"), white = hex("ffffff"), barOff = hex("5a5d63"), red = hex("ff9185"),
  kill = hex("6fdc6a"), assist = hex("ffd54a"), death = hex("ff7d70") }

T.look = "modern"
function T.C(key)
  local c = T.FIXED[key] or (T.LOOKS[T.look] or T.LOOKS.modern)[key]
  return c or T.FIXED.white
end
function T.rgb(key) local c = T.C(key) return c[1], c[2], c[3], c[4] or 1 end
function T.hexOf(key)
  local c = type(key) == "table" and key or T.C(key)
  return string.format("ff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
end
function T.color(text, key) return "|c" .. T.hexOf(key) .. tostring(text) .. "|r" end

-- K/D colours: green above 1.2, yellow from 0.8, red below
function T.kdKey(v) if v > 1.2 then return "up" elseif v >= 0.8 then return "mid" end return "dn" end

----------------------------------------------------------------------------------------------------
-- Painting
----------------------------------------------------------------------------------------------------

local painters = {}
function T.paint(fn) painters[#painters + 1] = fn fn() return fn end
function T.repaint() for _, fn in ipairs(painters) do pcall(fn) end end
function T.setLook(name) if T.LOOKS[name] then T.look = name end T.repaint() end

local function solid(t, key)
  local c = type(key) == "table" and key or T.C(key)
  t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
end
T.solid = solid

-- a hover light: a faint white wash under the text (never over it), shown while the mouse is on the frame.
-- (A texture in the HIGHLIGHT layer would draw on top of the frame's own text and hide it.)
function T.hover(frame, alpha)
  local t = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
  t:SetAllPoints()
  t:SetColorTexture(1, 1, 1, alpha or 0.08)
  t:Hide()
  if frame.HookScript then
    frame:HookScript("OnEnter", function() t:Show() end)
    frame:HookScript("OnLeave", function() t:Hide() end)
  end
  return t
end

function T.tex(parent, key, layer, sub)
  local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
  if key then T.paint(function() solid(t, key) end) end
  return t
end

-- a 1 pixel border in colour key (four textures)
function T.border(frame, key, layer)
  local e = {}
  for i = 1, 4 do e[i] = frame:CreateTexture(nil, layer or "BORDER", nil, 1) end
  e[1]:SetPoint("TOPLEFT") e[1]:SetPoint("TOPRIGHT") e[1]:SetHeight(1)
  e[2]:SetPoint("BOTTOMLEFT") e[2]:SetPoint("BOTTOMRIGHT") e[2]:SetHeight(1)
  e[3]:SetPoint("TOPLEFT") e[3]:SetPoint("BOTTOMLEFT") e[3]:SetWidth(1)
  e[4]:SetPoint("TOPRIGHT") e[4]:SetPoint("BOTTOMRIGHT") e[4]:SetWidth(1)
  frame.edges = e
  frame.edgeKey = key
  T.paint(function() for _, t in ipairs(e) do solid(t, frame.edgeKey) end end)
  return e
end
function T.setBorder(frame, key)
  frame.edgeKey = key
  for _, t in ipairs(frame.edges or {}) do solid(t, key) end
end

-- a frame with a background and an optional border
function T.box(parent, bg, edge, frameType)
  local f = CreateFrame(frameType or "Frame", nil, parent)
  f.bg = f:CreateTexture(nil, "BACKGROUND")
  f.bg:SetAllPoints()
  f.bgKey = bg
  T.paint(function() if f.bgKey then solid(f.bg, f.bgKey) f.bg:Show() else f.bg:Hide() end end)
  if edge then T.border(f, edge) end
  return f
end
function T.setBg(frame, key) frame.bgKey = key if key then solid(frame.bg, key) frame.bg:Show() else frame.bg:Hide() end end

function T.text(parent, size, key, justify, layer)
  local fs = parent:CreateFontString(nil, layer or "OVERLAY")
  if not fs:SetFont(T.FONT, size or 12, "") then fs:SetFont(STANDARD_TEXT_FONT or T.FONT, size or 12, "") end
  fs:SetJustifyH(justify or "LEFT")
  if fs.SetWordWrap then fs:SetWordWrap(false) end
  fs.colorKey = key or "ink"
  T.paint(function() fs:SetTextColor(T.rgb(fs.colorKey)) end)
  return fs
end
function T.setColor(fs, key) fs.colorKey = key fs:SetTextColor(T.rgb(key)) end
function T.wrap(fs, w)
  if fs.SetWordWrap then fs:SetWordWrap(true) end
  if w then fs:SetWidth(w) end
  return fs
end

-- a gold heading and a dim line under it (every page starts like this)
function T.heading(parent, size)
  local h = T.text(parent, size or 17, "gold")
  local d = T.text(parent, 12, "dim")
  d:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -3)
  return h, d
end

----------------------------------------------------------------------------------------------------
-- Tooltips: the game's own, a gold title and white text, on every part that is not obvious
----------------------------------------------------------------------------------------------------

function T.tip(frame, title, text, anchor)
  frame.tipTitle, frame.tipText = title, text
  if frame.tipHooked then return end
  frame.tipHooked = true
  if frame.EnableMouse and not frame:IsMouseEnabled() then frame:EnableMouse(true) end
  local function show(self)
    local tt, tx = self.tipTitle, self.tipText
    if type(tt) == "function" then tt, tx = tt(self) end
    if not tt or not GameTooltip then return end
    GameTooltip:SetOwner(self, anchor or "ANCHOR_RIGHT")
    GameTooltip:SetText(tt, 1, 0.82, 0)
    if tx and tx ~= "" then GameTooltip:AddLine(tx, 1, 1, 1, true) end
    GameTooltip:Show()
  end
  local function hide() if GameTooltip then GameTooltip:Hide() end end
  if frame.HookScript and frame:GetScript("OnEnter") then frame:HookScript("OnEnter", show) else frame:SetScript("OnEnter", show) end
  if frame.HookScript and frame:GetScript("OnLeave") then frame:HookScript("OnLeave", hide) else frame:SetScript("OnLeave", hide) end
end

----------------------------------------------------------------------------------------------------
-- Buttons. kind: "btn" (default), "go" (the gold main action), "quiet" (underlined text), "danger", "flat" (rows)
----------------------------------------------------------------------------------------------------

local function sizeToText(b, pad)
  local w = b.label:GetStringWidth() or 40
  if w < 10 then w = #(b.label:GetText() or "") * 7 end
  b:SetWidth(math.floor(w + (pad or 26) + 0.5))
end

function T.button(parent, text, w, h, kind)
  kind = kind or "btn"
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w or 80, h or 24)
  b.kind = kind
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  b.hl = T.hover(b)
  b.hl:SetAllPoints()
  b.hl:SetColorTexture(1, 1, 1, kind == "quiet" and 0 or 0.08)
  if kind ~= "quiet" and kind ~= "flat" then T.border(b, kind == "go" and "go" or "btnE") end
  b.label = T.text(b, 12.5, kind == "go" and "goI" or (kind == "quiet" and "dim") or (kind == "danger" and "red") or "ink", "CENTER")
  b.label:SetPoint("CENTER", 0, 0)
  b.under = b:CreateTexture(nil, "ARTWORK")
  b.under:SetHeight(1)
  b.under:SetPoint("BOTTOMLEFT", b.label, "BOTTOMLEFT", 0, -2)
  b.under:SetPoint("BOTTOMRIGHT", b.label, "BOTTOMRIGHT", 0, -2)
  b.under:SetShown(kind == "quiet")
  T.paint(function()
    if b.kind == "go" then solid(b.bg, "go") elseif b.kind == "quiet" or b.kind == "flat" then b.bg:SetColorTexture(0, 0, 0, 0)
    else solid(b.bg, "btn") end
    solid(b.under, b.label.colorKey)
  end)
  function b:SetLabel(t, fit)
    self.label:SetText(t)
    if fit or not w then sizeToText(self, kind == "quiet" and 2 or 26) end
  end
  b:SetLabel(text or "", not w)
  b:SetScript("OnClick", function(self, button) if self.onClick then self.onClick(self, button) end end)
  b:HookScript("OnEnter", function(self) if self.kind == "quiet" then T.setColor(self.label, "red") solid(self.under, "red") end end)
  b:HookScript("OnLeave", function(self) if self.kind == "quiet" then T.setColor(self.label, "dim") solid(self.under, "dim") end end)
  function b:SetEnabledLook(on)
    if on then self:Enable() self:SetAlpha(1) else self:Disable() self:SetAlpha(0.4) end
  end
  return b
end

-- a close button: a small red box with an X
function T.closeButton(parent, size)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(size or 22, size or 22)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  b.bg:SetColorTexture(0.62, 0.1, 0.07, 1)
  T.border(b, "gold")
  b.x = T.text(b, 15, "white", "CENTER")
  b.x:SetPoint("CENTER", 0, 1)
  b.x:SetText("x")
  b.hl = T.hover(b)
  b.hl:SetAllPoints()
  b.hl:SetColorTexture(1, 1, 1, 0.15)
  b:SetScript("OnClick", function(self) if self.onClick then self.onClick(self) end end)
  return b
end

-- a maximize button beside the close button: a square (maximize) or two squares (back to normal)
function T.maxButton(parent, size)
  size = size or 22
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(size, size)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  T.border(b, "btnE")
  b.hl = T.hover(b)
  b.hl:SetAllPoints()
  b.hl:SetColorTexture(1, 1, 1, 0.15)
  -- a square outline from four lines
  local function square(dx, dy, w, layer)
    local q = { }
    for i = 1, 4 do q[i] = b:CreateTexture(nil, layer or "ARTWORK") end
    function q.place(x, y, s)
      q[1]:ClearAllPoints() q[1]:SetPoint("TOPLEFT", b, "CENTER", x, y) q[1]:SetSize(s, 2)               -- top (thick, like a title bar)
      q[2]:ClearAllPoints() q[2]:SetPoint("TOPLEFT", b, "CENTER", x, y - s + 1) q[2]:SetSize(s, 1)       -- bottom
      q[3]:ClearAllPoints() q[3]:SetPoint("TOPLEFT", b, "CENTER", x, y) q[3]:SetSize(1, s)               -- left
      q[4]:ClearAllPoints() q[4]:SetPoint("TOPLEFT", b, "CENTER", x + s - 1, y) q[4]:SetSize(1, s)       -- right
    end
    function q.show(on) for i = 1, 4 do q[i]:SetShown(on) end end
    q.place(dx, dy, w)
    return q
  end
  b.big = square(-5, 5, 10)
  b.back = square(-2, 5, 7)
  b.front = square(-5, 2, 7, "OVERLAY")
  function b:SetMax(on)
    self.isMax = on
    self.big.show(not on)
    self.back.show(on)
    self.front.show(on)
  end
  T.paint(function()
    solid(b.bg, "btn")
    for _, q in ipairs({ b.big, b.back, b.front }) do for i = 1, 4 do solid(q[i], "ink") end end
  end)
  b:SetMax(false)
  b:SetScript("OnClick", function(self) if self.onClick then self.onClick(self) end end)
  return b
end

----------------------------------------------------------------------------------------------------
-- Segment switch: [Today | Week | Month | All time]
----------------------------------------------------------------------------------------------------

function T.seg(parent, labels, onPick, h)
  local s = CreateFrame("Frame", nil, parent)
  s.buttons, s.value = {}, 1
  h = h or 24
  T.border(s, "line")
  local x = 1
  for i, text in ipairs(labels) do
    local b = CreateFrame("Button", nil, s)
    b:SetHeight(h - 2)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.hl = T.hover(b)
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(1, 1, 1, 0.06)
    b.label = T.text(b, 12, "dim", "CENTER")
    b.label:SetPoint("CENTER")
    b.sep = b:CreateTexture(nil, "BORDER")
    b.sep:SetPoint("TOPRIGHT") b.sep:SetPoint("BOTTOMRIGHT") b.sep:SetWidth(1)
    b.sep:SetShown(i < #labels)
    b.i = i
    b:SetScript("OnClick", function(self)
      s:Set(self.i)
      if s.onPick then s.onPick(self.i) end
    end)
    s.buttons[i] = b
  end
  s.onPick = onPick
  function s:SetLabels(list)
    local px = 1
    for i, b in ipairs(self.buttons) do
      b.label:SetText(list[i] or "")
      local w = math.max(34, math.floor((b.label:GetStringWidth() or 30) + 20))
      b:SetWidth(w)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", self, "TOPLEFT", px, -1)
      px = px + w
    end
    self:SetSize(px + 1, h)
  end
  function s:Set(i)
    self.value = i
    for k, b in ipairs(self.buttons) do
      solid(b.bg, k == i and "sel" or "well")
      T.setColor(b.label, k == i and "gold" or "dim")
    end
  end
  T.paint(function()
    for _, b in ipairs(s.buttons) do solid(b.sep, "line") end
    s:Set(s.value)
  end)
  s:SetLabels(labels)
  return s
end

----------------------------------------------------------------------------------------------------
-- Toggle (on / off switch)
----------------------------------------------------------------------------------------------------

function T.toggle(parent, onChange)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(38, 20)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  T.border(b, "btnE")
  b.knob = b:CreateTexture(nil, "ARTWORK")
  b.knob:SetSize(14, 14)
  b.on = false
  function b:Set(on)
    self.on = on and true or false
    self.knob:ClearAllPoints()
    if self.on then
      self.knob:SetPoint("RIGHT", -3, 0)
      solid(self.bg, "toggleOn") T.setBorder(self, "toggleOnE") solid(self.knob, "white")
    else
      self.knob:SetPoint("LEFT", 3, 0)
      self.bg:SetColorTexture(0, 0, 0, 0.6) T.setBorder(self, "btnE") solid(self.knob, "dim")
    end
  end
  b:SetScript("OnClick", function(self)
    self:Set(not self.on)
    if onChange then onChange(self.on) end
  end)
  T.paint(function() b:Set(b.on) end)
  return b
end

----------------------------------------------------------------------------------------------------
-- Slider: a gold bar and a knob, the value beside it
----------------------------------------------------------------------------------------------------

function T.slider(parent, w, minV, maxV, step, fmt, onChange)
  local s = CreateFrame("Button", nil, parent)
  s:SetSize(w + 50, 20)
  s.track = CreateFrame("Frame", nil, s)
  s.track:SetSize(w, 6)
  s.track:SetPoint("LEFT", 0, 0)
  s.track.bg = s.track:CreateTexture(nil, "BACKGROUND")
  s.track.bg:SetAllPoints()
  s.track.bg:SetColorTexture(0, 0, 0, 0.6)
  T.border(s.track, "line")
  s.fill = s.track:CreateTexture(nil, "ARTWORK")
  s.fill:SetPoint("TOPLEFT") s.fill:SetPoint("BOTTOMLEFT")
  s.knob = s.track:CreateTexture(nil, "OVERLAY")
  s.knob:SetSize(9, 16)
  s.val = T.text(s, 12, "ink", "RIGHT")
  s.val:SetPoint("RIGHT", s, "RIGHT", 0, 0)
  s.val:SetWidth(44)
  s.value = minV
  local function fmtV(v) if type(fmt) == "function" then return fmt(v) end return string.format(fmt or "%d", v) end
  function s:Set(v)
    v = math.max(minV, math.min(maxV, v))
    v = math.floor((v - minV) / step + 0.5) * step + minV
    self.value = v
    local f = (v - minV) / math.max(1e-9, maxV - minV)
    self.fill:SetWidth(math.max(0.01, w * f))
    self.knob:ClearAllPoints()
    self.knob:SetPoint("CENTER", self.track, "LEFT", w * f, 0)
    self.val:SetText(fmtV(v))
  end
  local function fromCursor()
    local x = GetCursorPosition()
    local sc = s.track:GetEffectiveScale()
    local left = s.track:GetLeft()
    if not left then return end
    local f = (x / sc - left) / w
    local before = s.value
    s:Set(minV + f * (maxV - minV))
    if s.value ~= before and onChange then onChange(s.value) end
  end
  s:SetScript("OnMouseDown", function(self) self.drag = true fromCursor() end)
  s:SetScript("OnMouseUp", function(self) self.drag = false end)
  s:SetScript("OnUpdate", function(self) if self.drag then fromCursor() end end)
  s:SetScript("OnHide", function(self) self.drag = false end)
  s:EnableMouseWheel(true)
  s:SetScript("OnMouseWheel", function(self, d)
    local before = self.value
    self:Set(self.value + d * step)
    if self.value ~= before and onChange then onChange(self.value) end
  end)
  T.paint(function() solid(s.fill, "gold") solid(s.knob, "ink") end)
  s:Set(minV)
  return s
end

----------------------------------------------------------------------------------------------------
-- Drop-down: the choice and a gold arrow; a list opens under it
----------------------------------------------------------------------------------------------------

local openMenu
local function closeMenu() if openMenu then openMenu:Hide() openMenu = nil end end
T.closeMenu = closeMenu

function T.dropdown(parent, w, options, onPick)
  local d = CreateFrame("Button", nil, parent)
  d:SetSize(w or 160, 24)
  d.bg = d:CreateTexture(nil, "BACKGROUND")
  d.bg:SetAllPoints()
  T.border(d, "btnE")
  d.label = T.text(d, 12, "ink")
  d.label:SetPoint("LEFT", 8, 0)
  d.label:SetPoint("RIGHT", -20, 0)
  d.arrow = T.text(d, 10, "gold", "CENTER")
  d.arrow:SetPoint("RIGHT", -6, 0)
  d.arrow:SetText("v")
  d.hl = T.hover(d)
  d.hl:SetAllPoints()
  d.hl:SetColorTexture(1, 1, 1, 0.06)
  d.options, d.value = options or {}, 1
  T.paint(function() solid(d.bg, "well") end)
  function d:SetOptions(list) self.options = list self:Set(self.value) end
  function d:Set(i)
    self.value = i
    local o = self.options[i]
    self.label:SetText(type(o) == "table" and o[2] or o or "")
  end
  -- by key: options as { key, label } pairs
  function d:SetKey(k)
    for i, o in ipairs(self.options) do if type(o) == "table" and o[1] == k then self:Set(i) return end end
    self:Set(1)
  end
  function d:Key() local o = self.options[self.value] return type(o) == "table" and o[1] or self.value end
  d:SetScript("OnClick", function(self)
    if openMenu and openMenu.owner == self then closeMenu() return end
    closeMenu()
    local m = self.menu
    if not m then
      m = T.box(UIParent, "head", "btnE")
      m:SetFrameStrata("FULLSCREEN_DIALOG")
      m:EnableMouse(true)
      m.items = {}
      self.menu = m
    end
    m.owner = self
    m:SetScale(self:GetEffectiveScale() / (UIParent:GetEffectiveScale() or 1))
    for _, it in ipairs(m.items) do it:Hide() end
    for i, o in ipairs(self.options) do
      local it = m.items[i]
      if not it then
        it = CreateFrame("Button", nil, m)
        it:SetHeight(22)
        it.label = T.text(it, 12, "ink")
        it.label:SetPoint("LEFT", 8, 0)
        it.hl = T.hover(it)
        it.hl:SetAllPoints()
        it.hl:SetColorTexture(1, 1, 1, 0.08)
        m.items[i] = it
      end
      it:ClearAllPoints()
      it:SetPoint("TOPLEFT", m, "TOPLEFT", 1, -1 - (i - 1) * 22)
      it:SetPoint("TOPRIGHT", m, "TOPRIGHT", -1, -1 - (i - 1) * 22)
      it.label:SetText(type(o) == "table" and o[2] or o)
      T.setColor(it.label, i == self.value and "gold" or "ink")
      it:SetScript("OnClick", function()
        closeMenu()
        self:Set(i)
        if onPick then onPick(i, self:Key()) end
      end)
      it:Show()
    end
    m:SetSize(self:GetWidth(), #self.options * 22 + 2)
    m:ClearAllPoints()
    m:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -1)
    m:Show()
    openMenu = m
  end)
  d:SetScript("OnHide", function(self) if openMenu and openMenu.owner == self then closeMenu() end end)
  d:Set(1)
  return d
end

----------------------------------------------------------------------------------------------------
-- Input field with a grey hint while empty
----------------------------------------------------------------------------------------------------

function T.input(parent, w, hint, h)
  local e = CreateFrame("EditBox", nil, parent)
  e:SetSize(w or 200, h or 24)
  e:SetAutoFocus(false)
  e:SetFont(T.FONT, 12.5, "")
  e:SetTextInsets(8, 8, 0, 0)
  e:SetMaxLetters(60)
  e.bg = e:CreateTexture(nil, "BACKGROUND")
  e.bg:SetAllPoints()
  e.bg:SetColorTexture(0, 0, 0, 0.4)
  T.border(e, "line")
  e.hint = T.text(e, 12.5, "dim")
  e.hint:SetPoint("LEFT", 8, 0)
  e.hint:SetPoint("RIGHT", -8, 0)
  e.hint:SetText(hint or "")
  local function upd(self) self.hint:SetShown((self:GetText() or "") == "" and not self:HasFocus()) end
  e:SetScript("OnEditFocusGained", upd)
  e:SetScript("OnEditFocusLost", upd)
  e:SetScript("OnTextChanged", function(self, user) upd(self) if self.onChange then self.onChange(self:GetText() or "", user) end end)
  e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  e:SetScript("OnEnterPressed", function(self) if self.onEnter then self.onEnter(self:GetText() or "") end self:ClearFocus() end)
  T.paint(function() e:SetTextColor(T.rgb("ink")) end)
  function e:SetHint(t) self.hint:SetText(t) end
  return e
end

----------------------------------------------------------------------------------------------------
-- Class icons: the class's own icon on a square of its colour; names in class colour
----------------------------------------------------------------------------------------------------

T.CLASS_COLORS = {
  WARRIOR = hex("C69B6D"), PALADIN = hex("F48CBA"), HUNTER = hex("AAD372"), ROGUE = hex("FFF468"),
  PRIEST = hex("FFFFFF"), SHAMAN = hex("2f8cff"), MAGE = hex("3FC7EB"), WARLOCK = hex("9a9bf5"),
  DRUID = hex("FF7C0A"), DEATHKNIGHT = hex("C41E3A"), MONK = hex("00FF98"), DEMONHUNTER = hex("A330C9"),
  EVOKER = hex("33937F"),
}
T.CLASS_NAMES = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
  SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid", DEATHKNIGHT = "Death Knight", MONK = "Monk",
  DEMONHUNTER = "Demon Hunter", EVOKER = "Evoker" }

function T.classColor(c)
  local rc = c and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
  if rc and rc.r then return { rc.r, rc.g, rc.b, 1 } end
  return T.CLASS_COLORS[c or ""] or T.C("ink")
end
function T.className(c) return c and L(T.CLASS_NAMES[c] or c) or "" end
function T.classText(name, c) return T.color(name or "?", T.classColor(c)) end

local CLASS_SHEET = "Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"
local function setClassTexture(t, c)
  c = c or ""
  local atlas = "classicon-" .. c:lower()
  if C_Texture and C_Texture.GetAtlasInfo and t.SetAtlas then
    local ok, info = pcall(C_Texture.GetAtlasInfo, atlas)
    if ok and info then t:SetAtlas(atlas) return true end
  end
  local tc = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[c]
  if tc then
    t:SetTexture(CLASS_SHEET)
    t:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
    return true
  end
  t:SetTexture(nil)
  return false
end
T.setClassTexture = setClassTexture

function T.classIcon(parent, size)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(size or 18, size or 18)
  f.bg = f:CreateTexture(nil, "BACKGROUND")
  f.bg:SetAllPoints()
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetPoint("TOPLEFT", 1, -1)
  f.icon:SetPoint("BOTTOMRIGHT", -1, 1)
  T.border(f, "black")
  function f:Set(c)
    local col = T.classColor(c)
    self.bg:SetColorTexture(col[1], col[2], col[3], 1)
    self.icon:SetShown(setClassTexture(self.icon, c) and true or false)
  end
  f:Set(nil)
  return f
end

-- a class icon and a name in class colour, side by side (a "who")
function T.who(parent, size)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(160, size or 18)
  f.icon = T.classIcon(f, size or 18)
  f.icon:SetPoint("LEFT", 0, 0)
  f.name = T.text(f, 12.5, "ink")
  f.name:SetPoint("LEFT", f.icon, "RIGHT", 7, 0)
  function f:Set(name, c)
    self.icon:Set(c)
    self.name:SetText(name and T.classText(name, c) or "")
    self.name:SetWidth(0)
  end
  return f
end

----------------------------------------------------------------------------------------------------
-- Progress bar
----------------------------------------------------------------------------------------------------

function T.bar(parent, h, key)
  local b = CreateFrame("Frame", nil, parent)
  b:SetHeight(h or 6)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetAllPoints()
  b.bg:SetColorTexture(0, 0, 0, 0.5)
  b.fill = b:CreateTexture(nil, "ARTWORK")
  b.fill:SetPoint("TOPLEFT") b.fill:SetPoint("BOTTOMLEFT")
  b.key, b.frac = key or "gold", 0
  function b:Set(f, k)
    self.frac = math.max(0, math.min(1, tonumber(f) or 0))
    if k then self.key = k end
    solid(self.fill, self.key)
    local w = self:GetWidth()
    if not w or w <= 0 then w = self.w or 100 end
    self.fill:SetWidth(math.max(0.01, w * self.frac))
    self.fill:SetShown(self.frac > 0)
  end
  b:SetScript("OnSizeChanged", function(self) self:Set(self.frac) end)
  T.paint(function() b:Set(b.frac) end)
  return b
end

----------------------------------------------------------------------------------------------------
-- Scroll area: a frame whose child scrolls with the mouse wheel; a thin bar shows where you are
----------------------------------------------------------------------------------------------------

function T.scroll(parent)
  local sf = CreateFrame("ScrollFrame", nil, parent)
  local child = CreateFrame("Frame", nil, sf)
  child:SetSize(10, 10)
  sf:SetScrollChild(child)
  sf.child = child
  sf.bar = sf:CreateTexture(nil, "OVERLAY")
  sf.bar:SetWidth(4)
  sf:EnableMouseWheel(true)
  function sf:Update()
    local h = self:GetHeight() or 0
    local ch = self.child:GetHeight() or 0
    local max = math.max(0, ch - h)
    local cur = math.min(self:GetVerticalScroll() or 0, max)
    self:SetVerticalScroll(cur)
    if max <= 0 then self.bar:Hide() return end
    local bh = math.max(20, h * h / ch)
    self.bar:SetHeight(bh)
    self.bar:ClearAllPoints()
    self.bar:SetPoint("TOPRIGHT", self, "TOPRIGHT", -1, -((h - bh) * cur / max))
    solid(self.bar, "btnE")
    self.bar:Show()
  end
  sf:SetScript("OnMouseWheel", function(self, d)
    local max = math.max(0, (self.child:GetHeight() or 0) - (self:GetHeight() or 0))
    self:SetVerticalScroll(math.max(0, math.min(max, (self:GetVerticalScroll() or 0) - d * 40)))
    self:Update()
  end)
  sf:SetScript("OnSizeChanged", function(self, w) self.child:SetWidth(w or 10) self:Update() end)
  return sf
end

----------------------------------------------------------------------------------------------------
-- Table: a header row and rows of cells. cols = { { key, title, width, justify, kind, tip } }, kind:
--   nil (text), "who" ({ name, class }), "xp" (level and an XP bar: { level, frac }), "swatch" (a colour),
--   "button" ({ label, onClick, kind }), "mark" (kill / assist / death sign)
-- rows = { { cells = { [key] = value }, onClick, selected } }
----------------------------------------------------------------------------------------------------

local MARK_TEX = { kill = "mark_kill", assist = "mark_assist", death = "mark_death" }
function T.mark(parent, size)
  local t = parent:CreateTexture(nil, "ARTWORK")
  t:SetSize(size or 12, size or 12)
  function t:Kind(k)
    self:SetTexture(T.MEDIA .. (MARK_TEX[k] or "mark_kill"))
    local c = T.C(k == "death" and "death" or k == "assist" and "assist" or "kill")
    self:SetVertexColor(c[1], c[2], c[3], 1)
  end
  return t
end

function T.table(parent, cols, rowH, opts)
  opts = opts or {}
  local tb = CreateFrame("Frame", nil, parent)
  tb.cols, tb.rowH, tb.rows, tb.data = cols, rowH or 28, {}, {}
  tb.head = CreateFrame("Frame", nil, tb)
  tb.head:SetHeight(opts.noHead and 0.01 or 22)
  tb.head:SetPoint("TOPLEFT") tb.head:SetPoint("TOPRIGHT")
  tb.headLine = T.tex(tb.head, "line", "BORDER")
  tb.headLine:SetHeight(1)
  tb.headLine:SetPoint("BOTTOMLEFT") tb.headLine:SetPoint("BOTTOMRIGHT")
  tb.headLine:SetShown(not opts.noHead)
  tb.headBg = T.tex(tb.head, "head", "BACKGROUND")
  tb.headBg:SetAllPoints()
  tb.headBg:SetShown(not opts.noHead)
  tb.seps = {}
  tb.heads = {}
  local function colX(i)
    local x = 0
    for k = 1, i - 1 do x = x + (cols[k].width or 80) end
    return x
  end
  tb.colX = colX
  for i, c in ipairs(cols) do
    local h = CreateFrame("Button", nil, tb.head)
    h:SetSize(c.width or 80, 22)
    h:SetPoint("TOPLEFT", tb.head, "TOPLEFT", colX(i), 0)
    h.label = T.text(h, 12, "dim", c.justify or "LEFT")
    h.label:SetPoint("LEFT", 6, 0) h.label:SetPoint("RIGHT", -6, 0)
    if c.sort then h.hl = T.hover(h, 0.06) end
    h:SetShown(not opts.noHead)
    if c.tip then T.tip(h, c.tip[1], c.tip[2]) end
    if c.sort then
      h:SetScript("OnClick", function()
        if tb.sortKey == c.key then tb.sortDesc = not tb.sortDesc else tb.sortKey, tb.sortDesc = c.key, c.desc ~= false end
        tb:SetData(tb.data)
      end)
    end
    tb.heads[i] = h
  end
  function tb:SetTitles()
    for i, c in ipairs(self.cols) do
      local t = type(c.title) == "function" and c.title() or (c.title or "")
      if self.sortKey == c.key then t = t .. (self.sortDesc and " v" or " ^") end
      self.heads[i].label:SetText(t)
    end
  end
  local function newRow(n)
    local r = CreateFrame("Button", nil, tb)
    r:SetHeight(tb.rowH)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    r.line = r:CreateTexture(nil, "BORDER")
    r.line:SetHeight(1)
    r.line:SetPoint("BOTTOMLEFT") r.line:SetPoint("BOTTOMRIGHT")
    r.line:SetColorTexture(1, 1, 1, 0.045)
    r.hl = T.hover(r)
    r.cells = {}
    for i, c in ipairs(cols) do
      local cell
      if c.kind == "who" then
        cell = T.who(r, 18)
      elseif c.kind == "xp" then
        cell = CreateFrame("Frame", nil, r)
        cell.text = T.text(cell, 12.5, "ink", "CENTER")
        cell.text:SetPoint("CENTER", 0, 3)
        cell.bar = T.bar(cell, 3, "xp")
        cell.bar:SetWidth(38) cell.bar.w = 38
        cell.bar:SetPoint("TOP", cell.text, "BOTTOM", 0, -2)
      elseif c.kind == "swatch" then
        cell = r:CreateTexture(nil, "ARTWORK")
        cell:SetSize(20, 10)
      elseif c.kind == "button" then
        cell = T.button(r, "", nil, 22, "btn")
      elseif c.kind == "mark" then
        cell = T.mark(r, 12)
      elseif c.kind == "bar" then
        cell = CreateFrame("Frame", nil, r)
        cell.text = T.text(cell, 12, "ink", "RIGHT")
        cell.text:SetPoint("LEFT", 0, 0) cell.text:SetWidth(24)
        cell.bar = T.bar(cell, 10, "up")
        cell.bar:SetPoint("LEFT", cell.text, "RIGHT", 8, 0)
        cell.bar:SetPoint("RIGHT", cell, "RIGHT", 0, 0)
        cell.bar.bg:SetColorTexture(0, 0, 0, 0)
      else
        cell = T.text(r, c.size or 12.5, c.color or "ink", c.justify or "LEFT")
      end
      r.cells[i] = cell
    end
    r:SetScript("OnClick", function(self, b) if self.data and self.data.onClick then self.data.onClick(self.data, b) end end)
    tb:PlaceRow(r)
    return r
  end
  -- a cell in its column (x, w from tb:Layout)
  local function placeCell(r, cell, c)
    local x, w = c._x or 0, c._w or c.width or 80
    local j = c.justify or "LEFT"
    cell:ClearAllPoints()
    if c.kind == "xp" then
      cell:SetSize(w, tb.rowH) cell:SetPoint("LEFT", r, "LEFT", x, 0)
    elseif c.kind == "button" then
      cell:SetPoint("RIGHT", r, "LEFT", x + w - 6, 0)
    elseif c.kind == "bar" then
      cell:SetSize(math.max(20, w - 16), tb.rowH) cell:SetPoint("LEFT", r, "LEFT", x + 8, 0)
    elseif c.kind == "who" or c.kind == "mark" or c.kind == "swatch" then
      if j == "CENTER" then cell:SetPoint("CENTER", r, "LEFT", x + w / 2, 0)
      else cell:SetPoint("LEFT", r, "LEFT", x + 8, 0) end
    else
      cell:SetPoint("LEFT", r, "LEFT", x + 6, 0)
      cell:SetWidth(math.max(10, w - 12))
    end
  end
  function tb:PlaceRow(r)
    for i, c in ipairs(self.cols) do if r.cells[i] then placeCell(r, r.cells[i], c) end end
  end
  -- the columns' places: every column at least as wide as its title; the name column takes what is left
  function tb:Layout()
    local total, flex = 0, nil
    for i, c in ipairs(self.cols) do
      local need = math.ceil((self.heads[i].label:GetStringWidth() or 0) + 14)
      c._need = need
      c._w = math.max(c.width or 80, need)
      total = total + c._w
      if not flex and (c.flex or c.kind == "who") then flex = c end
    end
    local W = self:GetWidth() or 0
    if flex and W > 0 and math.abs(W - total) > 0.5 then
      local minW = math.max(flex._need, 120)
      local nw = math.max(minW, flex._w + (W - total))
      total = total + (nw - flex._w)
      flex._w = nw
    end
    local x = 0
    for i, c in ipairs(self.cols) do
      c._x = x
      local h = self.heads[i]
      h:ClearAllPoints()
      h:SetSize(c._w, 22)
      h:SetPoint("TOPLEFT", self.head, "TOPLEFT", x, 0)
      x = x + c._w
      -- a faint line between columns, from the header down through the rows
      if i < #self.cols then
        local sp = self.seps[i]
        if not sp then
          sp = self:CreateTexture(nil, "BORDER")
          sp:SetWidth(1)
          sp:SetColorTexture(1, 1, 1, 0.07)
          self.seps[i] = sp
        end
        sp:ClearAllPoints()
        sp:SetPoint("TOPLEFT", self, "TOPLEFT", x, -3)
        sp:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", x, 0)
        sp:SetShown(not opts.noSeps)
      end
    end
    for _, r in ipairs(self.rows) do self:PlaceRow(r) end
  end
  tb:SetScript("OnSizeChanged", function(self) self:Layout() end)
  function tb:SetData(data)
    self.data = data or {}
    local list = {}
    for i, d in ipairs(self.data) do list[i] = d end
    if self.sortKey then
      local k, desc = self.sortKey, self.sortDesc
      table.sort(list, function(a, b)
        local x, y = a.sort and a.sort[k], b.sort and b.sort[k]
        if x == nil then x = a.cells[k] end
        if y == nil then y = b.cells[k] end
        if type(x) == "table" then x = x[1] end
        if type(y) == "table" then y = y[1] end
        if x == nil and y == nil then return false end
        if x == nil then return false end
        if y == nil then return true end
        if type(x) ~= type(y) then x, y = tostring(x), tostring(y) end
        if type(x) == "string" then x, y = x:lower(), y:lower() if desc then return x > y end return x < y end
        if desc then return x > y end return x < y
      end)
    end
    self:SetTitles()
    self:Layout()
    local y = -(self.head:GetHeight() or 22)
    for n, d in ipairs(list) do
      local r = self.rows[n] or newRow(n)
      self.rows[n] = r
      r.data = d
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", self, "TOPLEFT", 0, y)
      r:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, y)
      y = y - self.rowH
      if d.selected then T.solid(r.bg, "sel")
      elseif n % 2 == 0 then r.bg:SetColorTexture(1, 1, 1, 0.035)
      else r.bg:SetColorTexture(0, 0, 0, 0) end
      r:EnableMouse(d.onClick ~= nil or opts.hover)
      for i, c in ipairs(self.cols) do
        local cell, v = r.cells[i], d.cells[c.key]
        if c.kind == "who" then cell:Set(v and v[1], v and v[2])
        elseif c.kind == "xp" then
          cell.text:SetText(v and v[1] and tostring(v[1]) or "")
          cell.bar:SetShown(v and v[2] ~= nil)
          cell.bar:Set(v and v[2] or 0)
        elseif c.kind == "swatch" then
          if v then cell:SetColorTexture(v[1], v[2], v[3], 1) cell:Show() else cell:Hide() end
        elseif c.kind == "button" then
          if v then
            cell.kind = v.kind or "btn"
            cell:SetLabel(v[1], true)
            cell.onClick = v.onClick
            cell:Show()
          else cell:Hide() end
        elseif c.kind == "mark" then
          if v then cell:Kind(v) cell:Show() else cell:Hide() end
        elseif c.kind == "bar" then
          cell.text:SetText(v and tostring(v[1]) or "")
          cell.bar:Set(v and v[2] or 0, v and v[3])
        else
          local text = v
          if type(v) == "table" then text = v[1] T.setColor(cell, v[2] or c.color or "ink") else T.setColor(cell, c.color or "ink") end
          cell:SetText(text ~= nil and tostring(text) or "")
        end
      end
      r:Show()
    end
    for n = #list + 1, #self.rows do self.rows[n]:Hide() end
    self:SetHeight((self.head:GetHeight() or 22) + #list * self.rowH)
    return #list
  end
  T.paint(function() tb:SetTitles() end)
  return tb
end

----------------------------------------------------------------------------------------------------
-- A card: a box in card colour with a line around it
----------------------------------------------------------------------------------------------------

function T.card(parent) return T.box(parent, "card", "line") end

-- a settings row: title, dim description under it, the control on the right; hover lights the row
function T.settingRow(parent, w, title, desc, control, h)
  local r = CreateFrame("Frame", nil, parent)
  r:SetSize(w, h or 44)
  r.hl = r:CreateTexture(nil, "BACKGROUND", nil, 1)
  r.hl:SetAllPoints()
  r.hl:SetColorTexture(1, 1, 1, 0.05)
  r.hl:Hide()
  r.line = r:CreateTexture(nil, "BORDER")
  r.line:SetHeight(1)
  r.line:SetPoint("BOTTOMLEFT") r.line:SetPoint("BOTTOMRIGHT")
  r.line:SetColorTexture(1, 1, 1, 0.05)
  r.title = T.text(r, 13, "ink")
  r.title:SetPoint("TOPLEFT", 12, -7)
  r.desc = T.text(r, 11.5, "dim")
  r.desc:SetPoint("TOPLEFT", r.title, "BOTTOMLEFT", 0, -3)
  r.title:SetText(title or "")
  r.desc:SetText(desc or "")
  r.titleKey, r.descKey = title, desc
  if control then
    control:SetParent(r)
    control:ClearAllPoints()
    control:SetPoint("RIGHT", r, "RIGHT", -12, 0)
    r.control = control
  end
  r:EnableMouse(true)
  -- the light stays on while the mouse is on the row's own control too
  local function on() r.hl:Show() end
  local function off() if not (r.IsMouseOver and r:IsMouseOver()) then r.hl:Hide() end end
  r:SetScript("OnEnter", on)
  r:SetScript("OnLeave", off)
  if control and control.HookScript then
    control:HookScript("OnEnter", on)
    control:HookScript("OnLeave", off)
  end
  return r
end
