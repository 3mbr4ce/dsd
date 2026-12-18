-- DSD: Deal Some Death - the announcer: kill popups and voice lines
--
-- Three popup styles:
--   fire    : burning seal of glow, flames, light rays, a slash and sparks; the title punches in. The effect
--             textures (Media\FX) are Grudgekeeper's (vBaustad/Grudgekeeper, MIT, (c) 2026 vebjorn), and so are
--             the whoosh / stamp / boom effect sounds (Media\Sounds\fx_*.ogg, made by its author with
--             ElevenLabs). The animation code here is DSD's own.
--   modern  : a flat dark card with an accent bar, sliding in (the DWD / AWA palette).
--   classic : a Blizzard dialog box with gold text.
--
-- Voice lines (Media\Sounds\<slot>.ogg) were supplied by the repo owner. Put your own files in
-- Media\Custom\<slot>.ogg (or .mp3), tick "Use my own sound files" and restart the game: the slot names are the
-- keys of SLOTS below. WoW addons cannot play video (.mp4); popups are textures and text animated in Lua.
local ADDON, DSD = ...
local Core = DSD.Core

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

-- every slot the announcer knows: title on the popup, colour tier, voice file (Media\Sounds\<slot>.ogg)
local SLOTS = {
  first_blood   = { title = "FIRST BLOOD!", tier = 1 },
  double_kill   = { title = "DOUBLE KILL!", tier = 2 },
  triple_kill   = { title = "TRIPLE KILL!", tier = 3 },
  ultra_kill    = { title = "ULTRA KILL!", tier = 4 },
  rampage       = { title = "RAMPAGE!", tier = 5 },
  killing_spree = { title = "KILLING SPREE!", tier = 2 },
  dominating    = { title = "DOMINATING!", tier = 2 },
  mega_kill     = { title = "MEGA KILL!", tier = 3 },
  unstoppable   = { title = "UNSTOPPABLE!", tier = 3 },
  wicked_sick   = { title = "WICKED SICK!", tier = 4 },
  monster_kill  = { title = "M-M-M-MONSTER KILL!", tier = 4 },
  godlike       = { title = "GODLIKE!", tier = 5 },
  holy_shit     = { title = "BEYOND GODLIKE!", tier = 6 },
  kill          = { title = "KILL", tier = 0 },
  -- played on your addon when a friend dies / gets a kill (sent over sync)
  an_ally_has_been_slain  = { title = "AN ALLY HAS BEEN SLAIN", tier = "death" },
  an_enemy_has_been_slain = { title = "AN ENEMY HAS BEEN SLAIN", tier = 1 },
}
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
for i = 1, #Announce.KILL_LINES do SLOTS[string.format("kill_%02d", i)] = { title = "KILL", tier = 0 } end
for i = 1, #Announce.DEATH_LINES do SLOTS[string.format("death_%02d", i)] = { title = "SLAIN", tier = "death" } end
for i = 1, #Announce.DEATH_LINES_F do SLOTS[string.format("death_f_%02d", i)] = { title = "SLAIN", tier = "death" } end
Announce.SLOTS = SLOTS
Announce.SLOT_ORDER = { "first_blood", "double_kill", "triple_kill", "ultra_kill", "rampage", "killing_spree",
  "dominating", "mega_kill", "unstoppable", "wicked_sick", "monster_kill", "godlike", "holy_shit", "kill_01", "kill_02", "kill_03", "kill_04", "kill_05", "kill_06", "kill_07", "kill_08",
  "kill_09", "kill_10", "an_enemy_has_been_slain", "an_ally_has_been_slain",
  "death_01", "death_02", "death_03", "death_04", "death_05", "death_06", "death_07", "death_08", "death_09", "death_10",
  "death_f_01", "death_f_02", "death_f_03", "death_f_04", "death_f_05", "death_f_06", "death_f_07", "death_f_08",
  "death_f_09", "death_f_10", "death_f_11", "death_f_12" }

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

-- "WoW sounds" mode (Core.S().voiceMode == "wow"): no voice lines at all, the game's own sounds instead, by
-- what happened. SOUNDKIT ids from the client (names first, the number if the name is missing).
local GAME_SOUNDS = {
  firstBlood = { "RAID_WARNING", 8959 },          -- the raid warning horn
  multi      = { "PVP_THROUGH_QUEUE", 8459 },     -- the battleground "ready" fanfare
  streak     = { "LEVELUPSOUND", 888 },           -- the level-up chime
  kill       = { "IG_QUEST_LIST_COMPLETE", 878 }, -- quest complete
  allyDown   = { "ALARM_CLOCK_WARNING_3", 12867 },-- alarm bell
  death      = { "READY_CHECK", 8960 },           -- ready check (time to run back)
}
local CATEGORY = {
  first_blood = "firstBlood", double_kill = "multi", triple_kill = "multi", ultra_kill = "multi", rampage = "multi",
  killing_spree = "streak", dominating = "streak", mega_kill = "streak", unstoppable = "streak", wicked_sick = "streak",
  monster_kill = "streak", godlike = "streak", holy_shit = "streak",
  an_enemy_has_been_slain = "kill", an_ally_has_been_slain = "allyDown",
}
local function gameSound(slot)
  local cat = CATEGORY[slot] or (slot:find("^kill_") and "kill") or (slot:find("^death_") and "death") or nil
  return cat and GAME_SOUNDS[cat]
end
Announce.GAME_SOUNDS = GAME_SOUNDS

-- a voice slot or an effect sound ("fx_whoosh"); custom files only replace voice slots
function Announce.sound(slot, force)
  local s = Core.S()
  if not force and (not s.sound or (s.volume or 100) <= 0) then return end
  local ch = s.channel or "Master"
  if s.voiceMode == "wow" and SLOTS[slot] then
    local g = gameSound(slot)
    local id = g and ((SOUNDKIT and SOUNDKIT[g[1]]) or g[2])
    if id and PlaySound then pcall(PlaySound, id, ch) end
    return
  end
  if s.customSounds and SLOTS[slot] then
    if play(CUSTOM .. slot .. ".ogg", ch) or play(CUSTOM .. slot .. ".mp3", ch) then return end
  end
  play(SOUNDS .. volumeDir(s.volume) .. slot .. ".ogg", ch)
end

local function cue(delay, slot, allowed)
  if not allowed then return end
  C_Timer.After(delay, function() Announce.sound(slot) end)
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
  pop.sparks = {}
  for i = 1, SPARKS do
    local a = (i / SPARKS) * math.pi * 2 + math.random() * 0.3
    pop.sparks[i] = { t = tex(pop, "spree_spark.tga", "OVERLAY", 0, true), a = a, v = 150 + math.random() * 160,
      s = 6 + math.random() * 8 }
  end

  -- modern card
  pop.card = CreateFrame("Frame", nil, pop)
  pop.card:SetPoint("CENTER", pop, "CENTER", 0, 0)
  pop.card:SetSize(440, 92)
  pop.card.bg = pop.card:CreateTexture(nil, "BACKGROUND")
  pop.card.bg:SetAllPoints()
  pop.card.accent = pop.card:CreateTexture(nil, "BORDER")
  pop.card.accent:SetPoint("TOPLEFT") pop.card.accent:SetPoint("BOTTOMLEFT")
  pop.card.accent:SetWidth(5)
  if DSD.Style then DSD.Style.setEdges(pop.card, { 0.2, 0.255, 0.333, 1 }, 1) end

  -- Blizzard dialog
  pop.dialog = CreateFrame("Frame", nil, pop, template)
  pop.dialog:SetPoint("CENTER", pop, "CENTER", 0, 0)
  pop.dialog:SetSize(460, 104)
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
  pop.moveHint:SetText("Drag me. Click \"Lock popup\" in /dsd settings when done.")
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
  for _, k in ipairs({ "glow", "rays", "flames", "slash", "smoke" }) do pop[k]:Hide() end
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
  if item.voice and soundOn then Announce.sound(item.voice) end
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
-- What gets announced
----------------------------------------------------------------------------------------------------

local function enqueue(item)
  if not Core.S().popups then
    -- popups off: the voice still plays
    if item.voice and not item.silent then Announce.sound(item.voice) end
    return
  end
  build()
  if #queue >= 6 then table.remove(queue, 1) end
  queue[#queue + 1] = item
  pop:Show()
end
Announce.enqueue = enqueue

function Announce.classColored(name, classFile)
  local c = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
  if c and c.colorStr then return "|c" .. c.colorStr .. name .. "|r" end
  return name or "?"
end

function Announce.foeText(r)
  local parts = {}
  if r.fl then parts[#parts + 1] = "Lv " .. r.fl end
  local cls = r.fc and LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[r.fc]
  if cls then parts[#parts + 1] = cls end
  local foe = Announce.classColored(r.foe or "?", r.fc)
  if #parts > 0 then foe = foe .. " (" .. table.concat(parts, " ") .. ")" end
  return foe
end

local function rumbleText(r)
  if not r.rumble then return nil end
  return string.format("RUMBLE  %d vs %d", 1 + #(r.allies or {}), #(r.enemies or {}))
end

function Announce.ownKill(rec, slots)
  for i, slot in ipairs(slots) do
    local meta = SLOTS[slot] or SLOTS.kill
    local count
    if rec.st and rec.st >= 3 then count = rec.st .. " kills without dying" end
    if slot == "double_kill" or slot == "triple_kill" or slot == "ultra_kill" or slot == "rampage" then
      count = (rec.mk or 2) .. " kills in a row"
    end
    local rt = rumbleText(rec)
    if rt then count = count and (count .. "  ·  " .. rt) or rt end
    local voice, title = slot, meta.title
    if slot == "kill" then                    -- a plain kill: a random pep line, short ones as the title
      local line
      voice, line = Announce.killLine()
      if #line <= 22 then title = line:upper() end
    end
    enqueue({ title = title, tier = meta.tier, voice = voice,
      sub = (i == 1) and ("You killed " .. Announce.foeText(rec)) or nil, count = count, noFx = i > 1 })
  end
end

function Announce.assist(rec)
  enqueue({ title = "ASSIST", tier = "assist", sub = Announce.foeText(rec) .. ", finished by " .. (rec.by or "?"),
    count = rumbleText(rec), small = true })
end

local lastKillLine
function Announce.killLine()
  local n = #Announce.KILL_LINES
  local i = math.random(1, n)
  if i == lastKillLine and n > 1 then i = i % n + 1 end
  lastKillLine = i
  return string.format("kill_%02d", i), Announce.KILL_LINES[i]
end

local lastDeathLine
-- which set: Core.S().deathCalls = "male" | "female" | "mixed" | "off"
function Announce.deathLine()
  local set = Core.S().deathCalls or "mixed"
  local pool = {}
  if set == "male" or set == "mixed" then
    for i, l in ipairs(Announce.DEATH_LINES) do pool[#pool + 1] = { string.format("death_%02d", i), l } end
  end
  if set == "female" or set == "mixed" then
    for i, l in ipairs(Announce.DEATH_LINES_F) do pool[#pool + 1] = { string.format("death_f_%02d", i), l } end
  end
  if #pool == 0 then return nil end
  local i = math.random(1, #pool)
  if pool[i][1] == lastDeathLine and #pool > 1 then i = i % #pool + 1 end   -- never the same line twice in a row
  lastDeathLine = pool[i][1]
  return pool[i][1], pool[i][2]
end

function Announce.death(rec)
  local ended = Core.run.ended or 0
  local voice, line
  voice, line = Announce.deathLine()
  -- a short line is the title itself; a long one goes under it
  local title, quote = "YOU HAVE BEEN SLAIN!", nil
  if line and #line <= 26 then title = line:upper() elseif line then quote = "\"" .. line .. "\"" end
  local streak = (ended >= 3) and ("your " .. ended .. " kill streak ended") or nil
  enqueue({ title = title, tier = "death", voice = voice, sub = "by " .. Announce.foeText(rec),
    count = (quote and streak) and (quote .. "  ·  " .. streak) or quote or streak })
end

-- "Kill streak: 4 (Dominating!)" / "Double Kill! · kill streak 2" from a kill record's streak and multi-kill
function Announce.streakText(r)
  local st, mk = r.st or 1, r.mk or 1
  local slots = Core.callouts({ streak = st, multi = mk })
  local calls = {}
  for _, slot in ipairs(slots) do
    local meta = SLOTS[slot]
    if meta and slot ~= "kill" and slot ~= "first_blood" then calls[#calls + 1] = meta.title end
  end
  return string.format("Kill streak: %d", st) .. (#calls > 0 and ("  (" .. table.concat(calls, ", ") .. ")") or "")
end

-- a friend's kill or death, live from sync: "An enemy has been slain" / "An ally has been slain".
-- The day's first kill in the friend group is First Blood for everyone, with its sound, whoever made it. Each
-- addon calls it once a day: if two friends kill within the same moment, the one whose record arrives first is
-- called out, and the stats then show whoever was really first by the records' times.
function Announce.friendEvent(r)
  local s = Core.S()
  if r.kind == "K" and r.t then
    local day = Core.dayKey(r.t)
    DSDDB.fbSeen = DSDDB.fbSeen or {}
    local fb = Core.firstBlood(day)
    if not DSDDB.fbSeen[day] and fb and fb.id == r.id then
      DSDDB.fbSeen[day] = r.id
      enqueue({ title = "FIRST BLOOD!", tier = 1, voice = "first_blood",
        sub = Announce.classColored(r.who, (DSDDB.chars[r.who] or {}).class) .. " drew first blood on " .. Announce.foeText(r),
        count = (r.z and ("in " .. r.z .. "  ·  ") or "") .. "a new day begins" })
      return
    end
  end
  local voice = (r.kind == "K") and "an_enemy_has_been_slain" or (r.kind == "D") and "an_ally_has_been_slain" or nil
  if not voice then return end
  local silent = not s.friendSounds
  -- the friend's own announcer: their multi-kill / streak calls, or a pep line for a plain kill
  local calls
  if r.kind == "K" and s.friendAnnouncer and not silent then
    calls = {}
    for _, slot in ipairs(Core.callouts({ streak = r.st or 1, multi = r.mk or 1 })) do
      calls[#calls + 1] = (slot == "kill") and (Announce.killLine()) or slot
    end
  end
  if calls and not s.friendPopups then
    Announce.sound(calls[#calls])          -- no popups: only the biggest call, so the voices don't overlap
    return
  end
  if not s.friendPopups then
    if not silent then Announce.sound(voice) end
    return
  end
  if r.kind == "K" then
    -- the title shows their streak call when they have one, the voice is the ally notification
    local slots = Core.callouts({ streak = r.st or 1, multi = r.mk or 1 })
    local meta = SLOTS[slots[#slots]] or SLOTS.kill
    enqueue({ title = "An enemy has been slain!", tier = meta.tier,
      voice = calls and calls[1] or voice, silent = silent, small = true, noFx = true,
      sub = Announce.classColored(r.who, (DSDDB.chars[r.who] or {}).class) .. " killed " .. Announce.foeText(r)
        .. (r.z and (" in " .. r.z) or ""),
      count = Announce.streakText(r) .. (rumbleText(r) and ("  ·  " .. rumbleText(r)) or "") })
    -- a multi-kill and a streak on the same kill: the second call follows as its own small popup
    for i = 2, #(calls or {}) do
      local m = SLOTS[slots[i]] or SLOTS.kill
      enqueue({ title = r.who .. ": " .. m.title, tier = m.tier, voice = calls[i], small = true, noFx = true })
    end
  else
    enqueue({ title = r.who .. " was slain", tier = "death", voice = voice, silent = silent, small = true, noFx = true,
      sub = "by " .. Announce.foeText(r) .. (r.z and (" in " .. r.z) or "") })
  end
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
  local rec = { foe = f[1], fc = f[2], fl = f[3], st = sim.streak, mk = sim.multi,
    rumble = sim.kills % 3 == 0 or nil, allies = { "Friend One" }, enemies = { f[1], "Someone Else" } }
  Announce.ownKill(rec, Core.callouts(sim))
  return sim.streak
end

function Announce.testReset() sim.kills, sim.streak, sim.multi, sim.lastAt = 0, 0, 0, nil end

-- every voice line in order
function Announce.testAll()
  for _, slot in ipairs(Announce.SLOT_ORDER) do
    local meta = SLOTS[slot]
    enqueue({ title = meta.title, tier = meta.tier, voice = slot, sub = "Sound test: " .. slot .. ".ogg", noFx = true })
  end
end

function Announce.unlock()
  build()
  Announce.moving = false
  queue = {}
  begin({ title = "DOUBLE KILL!", tier = 2, sub = "You killed Somebody (Lv 30 Rogue)", count = "Popup position",
    silent = true })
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
