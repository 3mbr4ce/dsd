-- DSD: Deal Some Death - the announcer: kill popups and voice lines
--
-- Three popup styles:
--   fire    : burning seal of glow, flames, light rays, a slash and sparks; the title punches in, the enemy's class
--             in a ring above it. The effect textures (Media\FX) are Grudgekeeper's (vBaustad/Grudgekeeper, MIT,
--             (c) 2026 vebjorn), and so are the whoosh / stamp / boom effect sounds (Media\Sounds\fx_*.ogg, made by
--             its author with ElevenLabs). The animation code here is DSD's own.
--   modern  : a flat dark card with an accent bar, sliding in.
--   classic : a Blizzard dialog box with gold text ("Blizzard" in the settings).
--
-- Calls (4.0.0). Every event that can be announced is a call (Announce.CALLS): the classic lines (first blood,
-- multi-kills, streaks, plain kills, deaths, friends) and the new ones (milestones, David vs Goliath, area captured
-- and liberated, nemesis, low-level fail, gravity fail). Per call: voice on / off, popup on / off, and the sound:
-- DSD's voice or one of your own files. Presets: Default, First blood only, Off; any change makes it Custom.
-- Voice lines setting: Classic (old lines only), New (new lines only) or Mixed (a new line replaces the old ones on
-- the same kill; between milestones the old lines play).
--
-- Voice lines (Media\Sounds\<slot>.ogg) were recorded by the repo owner. Own sound files: Media\Custom\01.ogg,
-- 02.ogg ... (or .mp3), found when the game starts; each call can pick one. WoW plays only .ogg and .mp3, and only
-- files that were there when the game started.
local ADDON, DSD = ...
local Core = DSD.Core
local L = function(...) return DSD.L(...) end

local Announce = {}
DSD.Announce = Announce

local MEDIA = "Interface\\AddOns\\DSD\\Media\\"
local FX = MEDIA .. "FX\\"
local SOUNDS = MEDIA .. "Sounds\\"
local CUSTOM = MEDIA .. "Custom\\"

-- tier colours: 0 plain kill ... 6 beyond godlike
local TIER = {
  [0] = { 1.00, 0.86, 0.55 }, [1] = { 1.00, 0.22, 0.18 }, [2] = { 1.00, 0.55, 0.10 }, [3] = { 1.00, 0.82, 0.10 },
  [4] = { 0.78, 0.35, 1.00 }, [5] = { 1.00, 0.10, 0.30 }, [6] = { 1.00, 0.30, 0.85 },
  death = { 0.65, 0.65, 0.70 }, assist = { 0.45, 0.85, 1.00 },
}

----------------------------------------------------------------------------------------------------
-- The calls. page: its settings page; name / when: the row in the settings; title: on the popup; new: one of the
-- 4.0.0 lines; slot: its sound file (a function for the lines with many files)
----------------------------------------------------------------------------------------------------

Announce.CALLS = {
  { id = "first_blood", page = "fb", name = "First Blood", when = "You get it", title = "First Blood!", tier = 1, slot = "first_blood" },
  { id = "friend_first_blood", page = "fb", name = "Friend's First Blood", when = "A friend gets it", title = "First Blood!", tier = 1, slot = "first_blood" },
  { id = "double_kill", page = "multi", name = "Double Kill", when = "2 kills", title = "Double Kill!", tier = 2, slot = "double_kill" },
  { id = "triple_kill", page = "multi", name = "Triple Kill", when = "3 kills", title = "Triple Kill!", tier = 3, slot = "triple_kill" },
  { id = "ultra_kill", page = "multi", name = "Ultra Kill", when = "4 kills", title = "Ultra Kill!", tier = 4, slot = "ultra_kill" },
  { id = "rampage", page = "multi", name = "Rampage", when = "5 or more", title = "Rampage!", tier = 5, slot = "rampage" },
  { id = "killing_spree", page = "streaks", name = "Killing Spree", when = "3 kills", title = "Killing Spree!", tier = 2, slot = "killing_spree" },
  { id = "dominating", page = "streaks", name = "Dominating", when = "4 kills", title = "Dominating!", tier = 2, slot = "dominating" },
  { id = "mega_kill", page = "streaks", name = "Mega Kill", when = "5 kills", title = "Mega Kill!", tier = 3, slot = "mega_kill" },
  { id = "unstoppable", page = "streaks", name = "Unstoppable", when = "6 kills", title = "Unstoppable!", tier = 3, slot = "unstoppable" },
  { id = "wicked_sick", page = "streaks", name = "Wicked Sick", when = "7 kills", title = "Wicked Sick!", tier = 4, slot = "wicked_sick" },
  { id = "monster_kill", page = "streaks", name = "Monster Kill", when = "8 kills", title = "M-M-M-Monster Kill!", tier = 4, slot = "monster_kill" },
  { id = "godlike", page = "streaks", name = "Godlike", when = "9 kills", title = "Godlike!", tier = 5, slot = "godlike" },
  { id = "holy_shit", page = "streaks", name = "Beyond Godlike", when = "10 or more", title = "Beyond Godlike!", tier = 6, slot = "holy_shit" },
  { id = "ms_lifetime", page = "miles", name = "Lifetime kills", when = "Every 100 kills", title = "%d Kills!", tier = 6, new = true,
    prio = 6, slot = function(n) return string.format("lifetime_%04d", n or 100) end },
  { id = "ms_streak", page = "miles", name = "Streak", when = "Every 5 in a row", title = "%d in a Row!", tier = 5, new = true,
    prio = 5, slot = function(n) return string.format("streak_%02d", n or 5) end },
  { id = "ms_session", page = "miles", name = "Kills today", when = "Every 5 kills", title = "%d Kills Today!", tier = 3, new = true,
    prio = 4, slot = function(n) return string.format("session_%02d", n or 5) end },
  { id = "kill", page = "special", name = "Kill", when = "Any other kill", title = "Kill", tier = 0, slot = "kill" },
  { id = "david", page = "special", name = "David vs Goliath", when = "Enemy 5+ levels above you", title = "David vs Goliath!", tier = 4, new = true, prio = 1, slot = "david_vs_goliath" },
  { id = "captured", page = "special", name = "Area captured", when = "You take over a zone", title = "Area Captured!", tier = 3, new = true, prio = 2, slot = "area_captured" },
  { id = "liberated", page = "special", name = "Area liberated", when = "You win back a zone", title = "Area Liberated!", tier = 5, new = true, prio = 3, slot = "area_liberated" },
  { id = "death", page = "deaths", name = "You died", when = "An enemy killed you", title = "You have been slain!", tier = "death", slot = "death" },
  { id = "nemesis", page = "deaths", name = "Nemesis", when = "Same enemy, 5th time or more", title = "Nemesis!", tier = "death", new = true, prio = 1, slot = "nemesis" },
  { id = "lowfail", page = "deaths", name = "Low-level fail", when = "Enemy 10+ levels below you", title = "Low-level Fail!", tier = "death", new = true, prio = 2, slot = "low_level_fail" },
  { id = "gravity", page = "deaths", name = "Gravity fail", when = "You fell to your death", title = "Gravity Fail!", tier = "death", new = true, prio = 1, slot = "gravity_fail" },
  { id = "enemy_slain", page = "fcalls", name = "Enemy slain", when = "A friend got a kill", title = "An enemy has been slain!", tier = 1, slot = "an_enemy_has_been_slain" },
  { id = "ally_slain", page = "fcalls", name = "Ally slain", when = "A friend died", title = "An ally has been slain!", tier = "death", slot = "an_ally_has_been_slain" },
}
local CALL = {}
for _, c in ipairs(Announce.CALLS) do CALL[c.id] = c end
Announce.CALL = CALL

-- the new 4.0.0 voice lines and what they say (they still need the owner's recordings; DSD ships stand-ins)
Announce.NEW_LINES = {
  session_05 = "Five kills today. Warming up!", session_10 = "Ten kills today!", session_15 = "Fifteen kills today. Busy day!",
  session_20 = "Twenty kills today. Somebody stop them!", session_25 = "Twenty-five kills today!",
  session_30 = "Thirty kills today. This is a massacre!", session_35 = "Thirty-five kills today!",
  session_40 = "Forty kills today. Legendary!", session_45 = "Forty-five kills today!",
  session_50 = "Fifty kills today. Go to bed!",
  streak_05 = "Five in a row!", streak_10 = "Ten in a row without dying!", streak_15 = "Fifteen in a row!",
  streak_20 = "Twenty in a row. Untouchable!", streak_25 = "Twenty-five in a row!", streak_30 = "Thirty in a row. Are you even human?",
  streak_35 = "Thirty-five in a row!", streak_40 = "Forty in a row!", streak_45 = "Forty-five in a row!",
  streak_50 = "Fifty in a row. Immortal!",
  lifetime_0100 = "One hundred kills!", lifetime_0200 = "Two hundred kills!", lifetime_0300 = "Three hundred kills!",
  lifetime_0400 = "Four hundred kills!", lifetime_0500 = "Five hundred kills. Half way to a thousand!",
  lifetime_0600 = "Six hundred kills!", lifetime_0700 = "Seven hundred kills!", lifetime_0800 = "Eight hundred kills!",
  lifetime_0900 = "Nine hundred kills!", lifetime_1000 = "One thousand kills. Thousand slayer!",
  nemesis = "Him again? Your nemesis strikes again!", david_vs_goliath = "David versus Goliath!",
  low_level_fail = "Killed by a lowbie. Embarrassing!", gravity_fail = "Gravity wins again!",
  area_captured = "Area captured!", area_liberated = "Area liberated!",
}

----------------------------------------------------------------------------------------------------
-- Settings per call and presets
----------------------------------------------------------------------------------------------------

Announce.PRESETS = { "default", "fbonly", "off", "custom" }

-- a call's settings as they apply now: { v = voice, p = popup, s = "dsd" or "01" ... }
function Announce.pref(id)
  local s = Core.S()
  local preset = s.preset or "default"
  if preset == "custom" then
    local c = s.calls and s.calls[id]
    if type(c) == "table" then return { v = c.v ~= false, p = c.p ~= false, s = c.s or "dsd" } end
    return { v = true, p = true, s = "dsd" }
  end
  local own = s.calls and s.calls[id]
  local file = type(own) == "table" and own.s or "dsd"
  if preset == "off" then return { v = false, p = false, s = file } end
  if preset == "fbonly" then
    local on = id == "first_blood" or id == "friend_first_blood"
    return { v = on, p = on, s = file }
  end
  return { v = true, p = true, s = file }
end

-- change one call (voice, popup or sound): the preset becomes Custom, keeping what was on before
function Announce.setPref(id, field, value)
  local s = Core.S()
  if s.preset ~= "custom" then
    local now = {}
    for _, c in ipairs(Announce.CALLS) do now[c.id] = Announce.pref(c.id) end
    s.calls = now
    s.preset = "custom"
  end
  s.calls[id] = s.calls[id] or { v = true, p = true, s = "dsd" }
  s.calls[id][field] = value
end

function Announce.setPreset(p)
  local s = Core.S()
  s.preset = p
  if p ~= "custom" then
    -- keep the sound files picked; voice and popup follow the preset
    for id, c in pairs(s.calls or {}) do if type(c) == "table" then s.calls[id] = { s = c.s } end end
  end
end

function Announce.resetCalls(page)
  local s = Core.S()
  for _, c in ipairs(Announce.CALLS) do
    if not page or c.page == page then if s.calls then s.calls[c.id] = nil end end
  end
end

----------------------------------------------------------------------------------------------------
-- Own sound files: Media\Custom\01.ogg, 02.ogg ... (or .mp3), looked for when the game starts. An addon cannot list
-- a folder, so DSD tries each number: PlaySoundFile answers whether the file is there, and the sound is stopped at
-- once. New files show only after a full restart of the game.
----------------------------------------------------------------------------------------------------

Announce.MAX_CUSTOM = 30
Announce.customFiles = {}          -- { { name = "01", file = path } }

function Announce.scanCustom()
  local out = {}
  if not PlaySoundFile then Announce.customFiles = out return out end
  for i = 1, Announce.MAX_CUSTOM do
    local name = string.format("%02d", i)
    for _, ext in ipairs({ ".ogg", ".mp3" }) do
      local path = CUSTOM .. name .. ext
      local ok, willPlay, handle = pcall(PlaySoundFile, path, "Master")
      if ok and willPlay then
        if handle and StopSound then pcall(StopSound, handle, 0) end
        out[#out + 1] = { name = name, file = path }
        break
      end
    end
  end
  Announce.customFiles = out
  return out
end

function Announce.customFile(name)
  for _, f in ipairs(Announce.customFiles) do if f.name == name then return f.file end end
  return nil
end

-- which calls use own file `name`
function Announce.usedBy(name)
  local out = {}
  for _, c in ipairs(Announce.CALLS) do if Announce.pref(c.id).s == name then out[#out + 1] = c end end
  return out
end

----------------------------------------------------------------------------------------------------
-- Sound
----------------------------------------------------------------------------------------------------

local function volumeDir(v)
  v = v or 100
  if v >= 88 then return "" end
  if v >= 63 then return "v75\\" end
  if v >= 38 then return "v50\\" end
  return "v25\\"
end

local function play(file, ch)
  if not PlaySoundFile then return false end
  local ok, willPlay = pcall(PlaySoundFile, file, ch)
  return ok and willPlay and true or false
end

-- a voice slot or an effect sound ("fx_whoosh"); custom: one of your own files ("01") instead
function Announce.sound(slot, force, custom)
  local s = Core.S()
  if not force and (not s.sound or (s.volume or 100) <= 0) then return end
  local ch = s.channel or "Master"
  if custom and custom ~= "dsd" then
    local file = Announce.customFile(custom)
    if file and play(file, ch) then return end
  end
  if s.customSounds and not slot:find("^fx_") then  -- before 4.0.0: Media\Custom\<slot>.ogg
    if play(CUSTOM .. slot .. ".ogg", ch) or play(CUSTOM .. slot .. ".mp3", ch) then return end
  end
  play(SOUNDS .. volumeDir(s.volume) .. slot .. ".ogg", ch)
end

local function cue(delay, slot, allowed)
  if not allowed then return end
  C_Timer.After(delay, function() Announce.sound(slot) end)
end

-- announcer calls ("You have been slain!" and funny variants) when you die in world PvP, one at random: death_01 ... death_10
Announce.DEATH_LINES = {
  "You have been slain!",
  "You have been slain. Again!",
  "You have been deleted!",
  "You have been humbled!",
  "You have been outplayed!",
  "Shut down! Back to the graveyard!",
  "You died. Blame the lag!",
  "Spirit healer! Party of one!",
  "Ouch! That one goes in the highlight reel!",
  "Revenge is now on the menu!",
}
-- a female voice teasing you about your death: death_f_01 ... death_f_12
Announce.DEATH_LINES_F = {
  "Aww, did you just die? Cute.",
  "Wow. You made that look easy. For them.",
  "Was that your plan? Bold.",
  "Don't worry, sweetie. The spirit healer likes you.",
  "Lying down already? It's not even nap time.",
  "Try pressing your buttons next time.",
  "You fought bravely. Just kidding.",
  "Oh honey. No.",
  "They will be laughing about that one for weeks.",
  "Back to the graveyard, champ!",
  "You have been slain, sweetie!",
  "Well. That was embarrassing.",
}
-- a plain kill (no bigger call): one of ten sarcastic pep lines at random, kill_01 ... kill_10
Announce.KILL_LINES = {
  "Well played. Not by them, though.",
  "GG. Easy game!",
  "Was that a player or a training dummy?",
  "Too easy. Keep going!",
  "Another one for the collection!",
  "Outstanding! Do it again!",
  "Sit down!",
  "Don't stop now, they're still coming!",
  "Flawless. Well, almost.",
  "Somebody call them a spirit healer!",
}

-- every sound slot, for /dsd sounds: the classic lines, then the 4.0.0 lines
Announce.SLOT_ORDER = { "first_blood", "double_kill", "triple_kill", "ultra_kill", "rampage", "killing_spree",
  "dominating", "mega_kill", "unstoppable", "wicked_sick", "monster_kill", "godlike", "holy_shit" }
for i = 1, #Announce.KILL_LINES do table.insert(Announce.SLOT_ORDER, string.format("kill_%02d", i)) end
table.insert(Announce.SLOT_ORDER, "an_enemy_has_been_slain")
table.insert(Announce.SLOT_ORDER, "an_ally_has_been_slain")
for i = 1, #Announce.DEATH_LINES do table.insert(Announce.SLOT_ORDER, string.format("death_%02d", i)) end
for i = 1, #Announce.DEATH_LINES_F do table.insert(Announce.SLOT_ORDER, string.format("death_f_%02d", i)) end
do
  local new = {}
  for slot in pairs(Announce.NEW_LINES) do new[#new + 1] = slot end
  table.sort(new)
  for _, slot in ipairs(new) do table.insert(Announce.SLOT_ORDER, slot) end
end

----------------------------------------------------------------------------------------------------
-- Popup frame
----------------------------------------------------------------------------------------------------

local pop
local queue = {}
local current, age = nil, 0
local DURATION, NEXT_AT = 2.5, 1.5       -- a queued popup cuts in after NEXT_AT; both follow the duration setting

local function timing()
  local d = tonumber(Core.S().popupDuration) or 2.5
  if d < 1 then d = 1 elseif d > 15 then d = 15 end
  DURATION, NEXT_AT = d, math.min(d * 0.6, 1.5 + (d - 2.5) * 0.25)
end
local SPARKS = 16

local function setFont(fs, path, size, flags)
  if not fs:SetFont(path, size, flags) then fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, flags) end
end

local function tex(parent, file, layer, sub, add)
  local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
  if file then t:SetTexture(FX .. file) end
  if add then t:SetBlendMode("ADD") end
  if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) t:SetTexelSnappingBias(0) end
  t:Hide()
  return t
end

local function build()
  if pop then return pop end
  local template = BackdropTemplateMixin and "BackdropTemplate" or nil
  pop = CreateFrame("Frame", "DSDPopup", UIParent)
  pop:SetSize(560, 170)
  pop:SetFrameStrata("HIGH")
  pop:SetClampedToScreen(true)
  pop:SetMovable(true)
  pop:EnableMouse(false)
  pop:Hide()

  -- fire
  pop.glow = tex(pop, "spree_glow.tga", "BACKGROUND", 0, true)
  pop.rays = tex(pop, "fx_rays.tga", "BACKGROUND", 1, true)
  pop.flames = tex(pop, "spree_flames.tga", "BORDER", 0, true)
  pop.smoke = tex(pop, "fx_smoke_puff.tga", "BACKGROUND", 2, false)
  pop.slash = tex(pop, "fx_slash.tga", "ARTWORK", 2, true)
  -- the enemy's class in a ring over the title (First Blood and the bigger calls, fire style)
  pop.ring = pop:CreateTexture(nil, "ARTWORK", nil, 3)
  pop.ring:SetTexture(MEDIA .. "ring")
  pop.ring:SetSize(46, 46)
  pop.ring:SetPoint("CENTER", pop, "CENTER", 0, 66)
  pop.ring:Hide()
  pop.cls = pop:CreateTexture(nil, "ARTWORK", nil, 4)
  pop.cls:SetSize(28, 28)
  pop.cls:SetPoint("CENTER", pop.ring, "CENTER", 0, 0)
  pop.cls:Hide()
  pop.sparks = {}
  for i = 1, SPARKS do
    local a = (i / SPARKS) * math.pi * 2 + math.random() * 0.3
    pop.sparks[i] = { t = tex(pop, "spree_spark.tga", "OVERLAY", 0, true), a = a, v = 150 + math.random() * 160,
      s = 6 + math.random() * 8 }
  end

  -- modern card
  pop.card = CreateFrame("Frame", nil, pop)
  pop.card:SetPoint("CENTER", pop, "CENTER", 0, -6)
  pop.card:SetSize(440, 112)
  pop.card.bg = pop.card:CreateTexture(nil, "BACKGROUND")
  pop.card.bg:SetAllPoints()
  pop.card.accent = pop.card:CreateTexture(nil, "BORDER")
  pop.card.accent:SetPoint("TOPLEFT") pop.card.accent:SetPoint("BOTTOMLEFT")
  pop.card.accent:SetWidth(5)
  if DSD.Style then DSD.Style.setEdges(pop.card, { 0.2, 0.255, 0.333, 1 }, 1) end

  -- Blizzard dialog
  pop.dialog = CreateFrame("Frame", nil, pop, template)
  pop.dialog:SetPoint("CENTER", pop, "CENTER", 0, -6)
  pop.dialog:SetSize(460, 126)
  if pop.dialog.SetBackdrop then
    pop.dialog:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
  end

  -- text, in a holder frame so it can be scaled (the punch)
  pop.holder = CreateFrame("Frame", nil, pop)
  pop.holder:SetSize(560, 60)
  pop.holder:SetPoint("CENTER", pop, "CENTER", 0, 14)
  pop.holder:SetFrameLevel(pop:GetFrameLevel() + 10)
  pop.title = pop.holder:CreateFontString(nil, "OVERLAY")
  pop.title:SetPoint("CENTER")
  setFont(pop.title, "Fonts\\FRIZQT__.TTF", 34, "THICKOUTLINE")
  pop.textLayer = CreateFrame("Frame", nil, pop)
  pop.textLayer:SetAllPoints()
  pop.textLayer:SetFrameLevel(pop:GetFrameLevel() + 10)
  pop.sub = pop.textLayer:CreateFontString(nil, "OVERLAY")
  pop.sub:SetPoint("TOP", pop.holder, "BOTTOM", 0, -4)
  setFont(pop.sub, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 14, "OUTLINE")
  pop.count = pop.textLayer:CreateFontString(nil, "OVERLAY")
  pop.count:SetPoint("TOP", pop.sub, "BOTTOM", 0, -3)
  setFont(pop.count, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "OUTLINE")

  pop.moveHint = pop.textLayer:CreateFontString(nil, "OVERLAY")
  pop.moveHint:SetPoint("BOTTOM", pop, "BOTTOM", 0, 4)
  setFont(pop.moveHint, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
  pop.moveHint:SetText(DSD.L("Drag me. Click Done in the DSD settings when it sits right."))
  pop.moveHint:Hide()
  pop.moveBg = pop:CreateTexture(nil, "BACKGROUND", nil, -1)
  pop.moveBg:SetAllPoints()
  pop.moveBg:SetColorTexture(0.2, 0.6, 1, 0.18)
  pop.moveBg:Hide()

  pop:SetScript("OnDragStart", function(self) self:StartMoving() end)
  pop:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    local ux, uy = UIParent:GetCenter()
    local sc = self:GetScale() / UIParent:GetScale()
    Core.S().popupPos = { x = x * sc - ux, y = y * sc - uy }
    Announce.place()
  end)
  pop:SetScript("OnUpdate", function(_, elapsed) Announce.update(elapsed) end)
  Announce.place()
  return pop
end

function Announce.place()
  if not pop then return end
  local p = Core.S().popupPos
  local scale = (Core.S().popupScale or 100) / 100 * ((current and current.small) and 0.62 or 1)
  pop:SetScale(scale)
  pop:ClearAllPoints()
  if type(p) == "table" and type(p.x) == "number" then
    pop:SetPoint("CENTER", UIParent, "CENTER", p.x / scale, p.y / scale)
  else
    pop:SetPoint("CENTER", UIParent, "CENTER", 0, 230 / scale)
  end
end

local function hideParts()
  for _, k in ipairs({ "glow", "rays", "flames", "slash", "smoke", "ring", "cls" }) do pop[k]:Hide() end
  for _, sp in ipairs(pop.sparks) do sp.t:Hide() end
  pop.card:Hide()
  pop.dialog:Hide()
  pop.holder:ClearAllPoints()
  pop.holder:SetPoint("CENTER", pop, "CENTER", 0, 14)
  pop.holder:SetScale(1)
  pop.holder:SetAlpha(1)
end

local function styleOf(item)
  return item.style or Core.S().popupStyle or "fire"
end

local function begin(item)
  build()
  current, age = item, 0
  Announce.place()
  hideParts()
  local style = styleOf(item)
  local c = TIER[item.tier] or TIER[0]
  if style == "fire" then
    setFont(pop.title, "Fonts\\SKURRI.TTF", 40, "THICKOUTLINE")
    pop.title:SetTextColor(c[1], c[2], c[3])
    pop.sub:SetTextColor(1, 0.92, 0.80)
    pop.count:SetTextColor(1, 0.75, 0.35)
    if item.class and type(item.tier) == "number" and item.tier >= 1 and DSD.Theme then
      pop.ring:Show()
      if DSD.Theme.setClassTexture(pop.cls, item.class) then pop.cls:Show() end
    end
  elseif style == "modern" then
    setFont(pop.title, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 28, "OUTLINE")
    pop.card:Show()
    pop.card.bg:SetColorTexture(0.067, 0.094, 0.153, 0.94)
    pop.card.accent:SetColorTexture(c[1], c[2], c[3], 1)
    pop.title:SetTextColor(c[1] * 0.4 + 0.6, c[2] * 0.4 + 0.6, c[3] * 0.4 + 0.6)
    pop.sub:SetTextColor(0.945, 0.961, 0.976)
    pop.count:SetTextColor(0.988, 0.827, 0.302)
  else
    setFont(pop.title, "Fonts\\MORPHEUS.TTF", 32, "OUTLINE")
    pop.dialog:Show()
    pop.title:SetTextColor(1, 0.82, 0)
    pop.sub:SetTextColor(1, 1, 1)
    pop.count:SetTextColor(0.86, 0.86, 0.86)
  end
  pop.title:SetText(item.title or "")
  pop.sub:SetText(item.sub or "")
  pop.count:SetText(item.count or "")
  pop:SetAlpha(1)
  pop:Show()

  local s = Core.S()
  local soundOn = not item.silent
  if item.voice and soundOn then Announce.sound(item.voice, false, item.custom) end
  if soundOn and not item.noFx then
    if style == "fire" then
      cue(0, "fx_whoosh", true)
      cue(0.14, "fx_stamp", true)
      cue(0.16, "fx_boom", type(item.tier) == "number" and item.tier >= 4)
    else
      cue(0.05, "fx_stamp", true)
    end
  end
  local _ = s
end

local function finish()
  current = nil
  if pop then pop:Hide() end
end

local function easeOut(x) x = math.min(1, math.max(0, x)) return 1 - (1 - x) * (1 - x) end

-- 4x4 flame sheet, 16 frames at 12 fps (Grudgekeeper's spree_flames.tga)
local function flameCell(t)
  local i = math.floor(t * 12) % 16
  local col, row = i % 4, math.floor(i / 4)
  return col / 4, (col + 1) / 4, row / 4, (row + 1) / 4
end

function Announce.update(elapsed)
  if Announce.moving then return end
  if not current then
    local nxt = table.remove(queue, 1)
    if nxt then begin(nxt) else pop:Hide() end
    return
  end
  age = age + elapsed
  timing()
  if #queue > 0 and age >= NEXT_AT then begin(table.remove(queue, 1)) return end
  if age >= DURATION then finish() return end

  local style = styleOf(current)
  local fade = 1
  if age > DURATION - 0.45 then fade = (DURATION - age) / 0.45 end
  pop:SetAlpha(math.max(0, fade))

  if style == "fire" then
    local c = TIER[current.tier] or TIER[0]
    local punch = 1 + 1.4 * (1 - easeOut(age / 0.2))
    pop.holder:SetScale(math.max(0.2, punch))
    pop.holder:SetAlpha(math.min(1, age / 0.08))
    -- glow, breathing
    local g = pop.glow
    g:ClearAllPoints() g:SetPoint("CENTER", pop, "CENTER", 0, 10)
    local gs = 300 + 30 * math.sin(age * 7)
    g:SetSize(gs * 1.8, gs * 0.75)
    g:SetVertexColor(c[1], c[2] * 0.7, c[3] * 0.5)
    g:SetAlpha(0.85 * math.min(1, age / 0.1)) g:Show()
    -- rays, turning
    local r = pop.rays
    r:ClearAllPoints() r:SetPoint("CENTER", pop, "CENTER", 0, 10)
    r:SetSize(380, 380)
    r:SetRotation(-age * 0.5)
    r:SetVertexColor(c[1], c[2], c[3])
    r:SetAlpha(0.45 * math.min(1, age / 0.25)) r:Show()
    -- flames behind the title
    local f = pop.flames
    f:ClearAllPoints() f:SetPoint("CENTER", pop, "CENTER", 0, 30)
    f:SetSize(260, 220)
    f:SetTexCoord(flameCell(age))
    f:SetAlpha(((type(current.tier) == "number" and current.tier >= 2) and 0.9 or 0.55) * math.min(1, age / 0.15)) f:Show()
    -- a puff of smoke as it lands
    local sm = pop.smoke
    if age < 0.9 then
      sm:ClearAllPoints() sm:SetPoint("CENTER", pop, "CENTER", 0, 6)
      local ss = 200 + age * 260
      sm:SetSize(ss * 1.6, ss * 0.6)
      sm:SetAlpha(0.5 * (1 - age / 0.9)) sm:SetVertexColor(0.3, 0.2, 0.2) sm:Show()
    else sm:Hide() end
    -- the slash across, in the first quarter second
    local sl = pop.slash
    if age < 0.35 then
      local k = easeOut(age / 0.35)
      sl:ClearAllPoints() sl:SetPoint("CENTER", pop, "CENTER", -260 + 520 * k, 14)
      sl:SetSize(480, 100) sl:SetRotation(-0.12)
      sl:SetVertexColor(1, 0.6 + 0.4 * c[2], 0.5)
      sl:SetAlpha(1 - k * 0.6) sl:Show()
    else sl:Hide() end
    -- sparks
    for _, sp in ipairs(pop.sparks) do
      local t = age - 0.15
      if t > 0 and t < 0.9 then
        local d = sp.v * (1 - math.exp(-2.2 * t)) / 2.2
        sp.t:ClearAllPoints()
        sp.t:SetPoint("CENTER", pop, "CENTER", math.cos(sp.a) * d * 1.6, math.sin(sp.a) * d * 0.7 - 120 * t * t + 14)
        sp.t:SetSize(sp.s, sp.s)
        sp.t:SetVertexColor(1, 0.7 + 0.3 * c[2], 0.4)
        sp.t:SetAlpha(1 - t / 0.9) sp.t:Show()
      else sp.t:Hide() end
    end
  elseif style == "modern" then
    pop.holder:SetScale(1)
    local k = easeOut(age / 0.2)
    pop.card:ClearAllPoints()
    pop.card:SetPoint("CENTER", pop, "CENTER", 0, (1 - k) * 30)
    pop.holder:ClearAllPoints()
    pop.holder:SetPoint("CENTER", pop, "CENTER", 0, 14 + (1 - k) * 30)
    pop.holder:SetAlpha(k)
  else
    pop.holder:SetScale(1 + 0.25 * (1 - easeOut(age / 0.15)))
    pop.holder:SetAlpha(math.min(1, age / 0.12))
  end
end

----------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------
-- What gets announced
----------------------------------------------------------------------------------------------------

local function enqueue(item)
  if not Core.S().popups or item.noPopup then
    -- popups off: the voice still plays
    if item.voice and not item.silent then Announce.sound(item.voice, false, item.custom) end
    return
  end
  build()
  if #queue >= 6 then table.remove(queue, 1) end
  queue[#queue + 1] = item
  pop:Show()
end
Announce.enqueue = enqueue

function Announce.classColored(name, classFile)
  if DSD.Theme then return DSD.Theme.classText(name or "?", classFile) end
  return name or "?"
end

function Announce.foeText(r)
  local parts = {}
  if r.fl then parts[#parts + 1] = L("Level %s", r.fl > 0 and r.fl or "??") end
  if r.fc and DSD.Theme then parts[#parts + 1] = DSD.Theme.className(r.fc) end
  local foe = Announce.classColored(r.foe or "?", r.fc)
  if #parts > 0 then foe = foe .. " (" .. table.concat(parts, " ") .. ")" end
  return foe
end

local function rumbleText(r)
  if not r.rumble then return nil end
  return string.format("%d vs %d", 1 + #(r.allies or {}), #(r.enemies or {}))
end

local lastKillLine
function Announce.killLine()
  local n = #Announce.KILL_LINES
  local i = math.random(1, n)
  if i == lastKillLine and n > 1 then i = i % n + 1 end
  lastKillLine = i
  return string.format("kill_%02d", i), L(Announce.KILL_LINES[i])
end

local lastDeathLine
-- which set: Core.S().deathCalls = "male" | "female" | "mixed" (both)
function Announce.deathLine()
  local set = Core.S().deathCalls or "mixed"
  if set == "off" then return nil end
  local pool = {}
  if set == "male" or set == "mixed" then
    for i, l in ipairs(Announce.DEATH_LINES) do pool[#pool + 1] = { string.format("death_%02d", i), l } end
  end
  if set == "female" or set == "mixed" then
    for i, l in ipairs(Announce.DEATH_LINES_F) do pool[#pool + 1] = { string.format("death_f_%02d", i), l } end
  end
  local i = math.random(1, #pool)
  if pool[i][1] == lastDeathLine and #pool > 1 then i = i % #pool + 1 end   -- never the same line twice in a row
  lastDeathLine = pool[i][1]
  return pool[i][1], L(pool[i][2])
end

-- the sound slot of a call (n: the milestone's number)
function Announce.slotOf(id, n)
  local c = CALL[id]
  if not c then return id end
  if type(c.slot) == "function" then return c.slot(n) end
  if id == "kill" then return (Announce.killLine()) end
  if id == "death" then return (Announce.deathLine()) end
  return c.slot
end

-- one popup for a call; voiced: whether its voice may play (the voice lines setting decides)
local function item(id, voiced, fields)
  local c = CALL[id]
  local p = Announce.pref(id)
  local it = fields or {}
  it.call = id
  it.tier = it.tier or c.tier
  it.title = it.title or L(c.title)
  if voiced and p.v then
    it.voice = it.voice or Announce.slotOf(id, it.n)
    it.custom = p.s
  else
    it.voice = nil
  end
  it.noPopup = not p.p
  if it.noPopup and not it.voice then return nil end
  return it
end

-- the best of the new calls that fit, by priority
local function bestNew(list)
  local best
  for _, x in ipairs(list) do
    local c = CALL[x.id]
    if c and (not best or c.prio > CALL[best.id].prio) then best = x end
  end
  return best
end

local function voiceSet() return Core.S().voiceSet or "mixed" end

-- your kill. ctx: firstBlood, multi, streak, milestones { lifetime, streak, session }, goliath, captured, liberated
function Announce.ownKill(rec, ctx)
  ctx = ctx or {}
  local classic = Core.callouts({ firstBlood = ctx.firstBlood, multi = ctx.multi or rec.mk or 1, streak = ctx.streak or rec.st or 1 })
  local news = {}
  local m = ctx.milestones or {}
  if m.lifetime then news[#news + 1] = { id = "ms_lifetime", n = m.lifetime } end
  if m.streak then news[#news + 1] = { id = "ms_streak", n = m.streak } end
  if m.session then news[#news + 1] = { id = "ms_session", n = m.session } end
  if ctx.liberated then news[#news + 1] = { id = "liberated", zone = ctx.liberated } end
  if ctx.captured then news[#news + 1] = { id = "captured", zone = ctx.captured } end
  if ctx.goliath then news[#news + 1] = { id = "david" } end
  local best = bestNew(news)
  local set = voiceSet()
  local foe = L("You killed %s", Announce.foeText(rec))
  local streakText = (rec.st and rec.st >= 3) and L("%d in a row", rec.st) or nil
  local rt = rumbleText(rec)
  local function count(text) if rt then return text and (text .. "  ·  " .. rt) or rt end return text end
  local out = {}
  if best and set ~= "classic" then
    -- mixed or new: the new line replaces the old ones on this kill
    local c = CALL[best.id]
    local title = c.title:find("%%d") and L(c.title, best.n or 0) or L(c.title)
    local note
    if best.zone and DSD.Stats then note = DSD.Stats.zoneName(best.zone) end
    if best.id == "david" and rec.fl and rec.ml then note = L("%d levels above you", math.max(5, rec.fl - rec.ml)) end
    local olds = {}
    for _, slot in ipairs(classic) do if slot ~= "kill" then olds[#olds + 1] = L(CALL[slot] and CALL[slot].name or slot) end end
    if #olds > 0 then note = (note and (note .. "  ·  ") or "") .. table.concat(olds, ", ") end
    out[#out + 1] = item(best.id, true, { n = best.n, title = title, sub = foe, count = count(note or streakText), class = rec.fc })
  else
    -- the classic calls, one after the other; in "new lines only" they show without their voice
    local voiced = set ~= "new"
    for i, slot in ipairs(classic) do
      local c = CALL[slot] or CALL.kill
      local cnt = streakText
      if c.page == "multi" then cnt = L("%d kills in a row", rec.mk or 2) end
      local title
      if slot == "kill" then
        local voice, line = Announce.killLine()
        title = (#line <= 24) and line or L("Kill")
        local it = item("kill", voiced, { title = title, voice = voice, sub = (i == 1) and foe or nil, count = count(cnt), small = true,
          class = rec.fc, noFx = i > 1 })
        out[#out + 1] = it
      else
        out[#out + 1] = item(slot, voiced, { sub = (i == 1) and foe or nil, count = count(cnt), class = rec.fc, noFx = i > 1 })
      end
    end
    -- in "classic" a new call still shows, without its voice
    if best and set == "classic" then
      local c = CALL[best.id]
      local title = c.title:find("%%d") and L(c.title, best.n or 0) or L(c.title)
      out[#out + 1] = item(best.id, false, { n = best.n, title = title, sub = foe, noFx = true, class = rec.fc })
    end
  end
  for _, it in ipairs(out) do if it then enqueue(it) end end
  return out
end

function Announce.assist(rec)
  enqueue({ title = L("Assist"), tier = "assist", sub = L("%s, finished by %s", Announce.foeText(rec), rec.by or "?"),
    count = rumbleText(rec), small = true })
end

-- your death by an enemy player. ctx: nemesis (how often this enemy killed you), lowfail, ended (your streak)
function Announce.death(rec, ctx)
  ctx = ctx or {}
  local ended = ctx.ended or (Core.run and Core.run.ended) or 0
  local set = voiceSet()
  local news = {}
  if ctx.lowfail then news[#news + 1] = { id = "lowfail" } end
  if (ctx.nemesis or 0) >= (DSD.Stats and DSD.Stats.NEMESIS_AT or 5) then news[#news + 1] = { id = "nemesis" } end
  local best = bestNew(news)
  local by = L("Killed by %s", Announce.foeText(rec))
  local streak = (ended >= 3) and L("Your streak ended at %d", ended) or nil
  local out
  if best and set ~= "classic" then
    local note = best.id == "nemesis" and L("Killed you %d times", ctx.nemesis or 5)
      or L("%d levels below you", math.max(10, (rec.ml or 0) - (rec.fl or 0)))
    out = item(best.id, true, { sub = by, count = streak and (note .. "  ·  " .. streak) or note, small = true })
  else
    local voice, line = Announce.deathLine()
    local title, quote = L("You have been slain!"), nil
    if line and #line <= 26 then title = line elseif line then quote = "\"" .. line .. "\"" end
    out = item("death", set ~= "new", { title = title, voice = voice, sub = by,
      count = (quote and streak) and (quote .. "  ·  " .. streak) or quote or streak, small = true })
    if best and set == "classic" then
      local extra = item(best.id, false, { sub = by, small = true, noFx = true })
      if extra then enqueue(extra) end
    end
  end
  if out then enqueue(out) end
  return out
end

-- you fell to your death: no death in your stats, only this call
function Announce.fall()
  local it = item("gravity", voiceSet() ~= "classic", { sub = L("Falling does not count. Your streak goes on."), small = true })
  if it then enqueue(it) end
  return it
end

-- "Kill streak: 4 (Dominating!)" from a kill record's streak and multi-kill
function Announce.streakText(r)
  local st, mk = r.st or 1, r.mk or 1
  local calls = {}
  for _, slot in ipairs(Core.callouts({ streak = st, multi = mk })) do
    local c = CALL[slot]
    if c and slot ~= "kill" and slot ~= "first_blood" then calls[#calls + 1] = L(c.name) end
  end
  return L("Kill streak: %d", st) .. (#calls > 0 and ("  (" .. table.concat(calls, ", ") .. ")") or "")
end

-- a friend's kill or death, live from sync. The day's first kill in the friend group is First Blood for everyone,
-- whoever made it (each addon calls it once a day). With "Same as my calls" a friend's kill plays the calls your own
-- kill would (their multi-kill and streak), each as you set them; else "An enemy has been slain".
function Announce.friendEvent(r)
  local s = Core.S()
  local cls = (DSDDB.chars[r.who] or {}).class
  local name = Announce.classColored(r.who, cls)
  if r.kind == "K" and r.t then
    local day = Core.dayKey(r.t)
    DSDDB.fbSeen = DSDDB.fbSeen or {}
    local fb = Core.firstBlood(day)
    if not DSDDB.fbSeen[day] and fb and fb.id == r.id then
      DSDDB.fbSeen[day] = r.id
      local it = item("friend_first_blood", true, { title = L("First Blood!"),
        sub = L("%s drew first blood on %s", name, Announce.foeText(r)), count = L("A new day begins"), class = r.fc })
      if it then enqueue(it) end
      return it
    end
  end
  if r.kind ~= "K" and r.kind ~= "D" then return end
  if not s.friendSounds then
    -- the friends' calls are switched off
    return
  end
  if r.kind == "D" then
    local it = item("ally_slain", true, { title = L("%s was slain", r.who), sub = L("Killed by %s", Announce.foeText(r)),
      small = true, noFx = true })
    if it then enqueue(it) end
    return it
  end
  local calls = Core.callouts({ streak = r.st or 1, multi = r.mk or 1 })
  local big = calls[#calls]
  local it
  if s.friendAnnouncer and big ~= "kill" then
    local c = CALL[big]
    it = item(big, true, { title = r.who .. ": " .. L(c.title), sub = L("Killed %s", Announce.foeText(r)),
      count = (r.st and r.st >= 3) and L("%d in a row", r.st) or nil, small = true, noFx = true, tier = c.tier })
  else
    local c = CALL.enemy_slain
    it = item("enemy_slain", true, { title = L(c.title), sub = L("%s killed %s", name, Announce.foeText(r)),
      count = Announce.streakText(r), small = true, noFx = true })
  end
  if it then enqueue(it) end
  return it
end

----------------------------------------------------------------------------------------------------
-- Tests and moving
----------------------------------------------------------------------------------------------------

local sim = { kills = 0, streak = 0, multi = 0 }
local FOES = { { "Grimtusk Bloodaxe", "WARRIOR", 34 }, { "Shadra Nightwhisper", "ROGUE", 31 },
  { "Velka Ashborn", "MAGE", 36 }, { "Thorgar Ironhide", "PALADIN", 33 }, { "Mirael Duskfall", "PRIEST", 35 } }

-- each click: the next kill of a pretend kill streak (multi-kills inside the window, as in a fight)
function Announce.testNext()
  sim.kills, sim.streak = sim.kills + 1, sim.streak + 1
  sim.firstBlood = sim.kills == 1
  sim.multi = (sim.lastAt and GetTime() - sim.lastAt <= (Core.S().multiWindow or 18)) and sim.multi + 1 or 1
  sim.lastAt = GetTime()
  local f = FOES[(sim.kills - 1) % #FOES + 1]
  local rec = { foe = f[1], fc = f[2], fl = f[3], ml = 33, st = sim.streak, mk = sim.multi,
    rumble = sim.kills % 3 == 0 or nil, allies = { "Friend One" }, enemies = { f[1], "Someone Else" } }
  Announce.ownKill(rec, { firstBlood = sim.firstBlood, multi = sim.multi, streak = sim.streak,
    milestones = DSD.Stats and DSD.Stats.milestones(nil, sim.streak, sim.kills) or {} })
  return sim.streak
end

function Announce.testReset() sim.kills, sim.streak, sim.multi, sim.lastAt = 0, 0, 0, nil end

-- one call as it would come: popup and voice, whatever the presets say (the Test buttons in the settings)
function Announce.testCall(id)
  local c = CALL[id]
  if not c then return end
  local p = Announce.pref(id)
  local f = FOES[math.random(#FOES)]
  local rec = { foe = f[1], fc = f[2], fl = f[3] }
  local title = c.title:find("%%d") and L(c.title, ({ ms_lifetime = 100, ms_streak = 5, ms_session = 5 })[id] or 5) or L(c.title)
  local n = ({ ms_lifetime = 100, ms_streak = 5, ms_session = 5 })[id]
  local sub = (c.page == "deaths") and L("Killed by %s", Announce.foeText(rec)) or L("You killed %s", Announce.foeText(rec))
  if c.page == "fcalls" or id == "friend_first_blood" then sub = L("Kira Stonewell killed %s", Announce.foeText(rec)) end
  local small = id == "kill" or c.page == "deaths" or c.page == "fcalls"
  local voice = Announce.slotOf(id, n)
  if id == "kill" then local v, line = Announce.killLine() voice = v if #line <= 24 then title = line end end
  enqueue({ title = title, tier = c.tier, voice = voice, custom = p.s, sub = sub, count = L("Test"), class = rec.fc,
    small = small })
end

-- your own file `name` on its own
function Announce.testFile(name)
  local f = Announce.customFile(name)
  if f then play(f, Core.S().channel or "Master") end
end

-- every voice line in order (/dsd sounds)
function Announce.testAll()
  for _, slot in ipairs(Announce.SLOT_ORDER) do
    enqueue({ title = slot, tier = 0, voice = slot, sub = L("Sound test: %s", slot .. ".ogg"), noFx = true, small = true })
  end
end

function Announce.unlock()
  build()
  Announce.moving = false
  queue = {}
  begin({ title = L("Mega Kill!"), tier = 3, sub = L("You killed %s", "Grimtusk Bloodaxe"), count = L("Popup position"),
    silent = true, class = "WARRIOR" })
  Announce.update(0.5)
  Announce.moving = true
  pop:SetAlpha(1)
  pop:EnableMouse(true)
  pop:RegisterForDrag("LeftButton")
  pop.moveHint:Show() pop.moveBg:Show()
end

function Announce.lock()
  if not pop then return end
  Announce.moving = false
  pop:EnableMouse(false)
  pop.moveHint:Hide() pop.moveBg:Hide()
  finish()
end

function Announce.resetPosition()
  Core.S().popupPos = nil
  Announce.place()
end
