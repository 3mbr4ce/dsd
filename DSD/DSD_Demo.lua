-- DSD: Deal Some Death - demo mode: made-up friends, fights and stats, to see DSD populated (screenshots).
-- Display only. While it is on, DSDDB's friends / records / chars / best / fbSeen point at demo tables; the real
-- ones are kept aside here and put back when it is switched off, at logout (before the game saves DSDDB) and
-- around every game event and sync message, so tracking and sync keep working on your real data and nothing
-- made up is ever saved or sent. Not saved: every login starts with demo mode off.
local ADDON, DSD = ...
local Core = DSD.Core

local Demo = { on = false, swapped = false }
DSD.Demo = Demo

local FIELDS = { "friends", "records", "chars", "best", "fbSeen", "runs", "liberated" }
local real, fake = {}, {}

local FRIENDS = {
  { "Kira Stonewell", "PALADIN", "Human" }, { "Thalia Brightwind", "PRIEST", "NightElf" },
  { "Borin Deepforge", "WARRIOR", "Dwarf" }, { "Nyx Ravencrest", "ROGUE", "Human" },
  { "Elandra Moonveil", "MAGE", "Gnome" }, { "Garrick Hale", "HUNTER", "Dwarf" },
}
local ENEMIES = {
  { "Grimtusk Bloodaxe", "WARRIOR", "Orc" }, { "Shadra Nightwhisper", "ROGUE", "Undead" },
  { "Velka Ashborn", "MAGE", "Troll" }, { "Thrall Ironjaw", "SHAMAN", "Orc" },
  { "Mirael Duskfall", "PRIEST", "Undead" }, { "Kazrik Venomfang", "HUNTER", "Troll" },
  { "Morgra Hollowskull", "WARLOCK", "Undead" }, { "Tahu Stormhoof", "DRUID", "Tauren" },
  { "Zul Rattlebones", "WARLOCK", "Troll" }, { "Brakka Skullsplit", "WARRIOR", "Orc" },
  { "Sylas Graves", "ROGUE", "Undead" }, { "Oonu Thunderhorn", "SHAMAN", "Tauren" },
}
local ZONES = { "Hillsbrad Foothills", "Stranglethorn Vale", "Arathi Highlands", "Ashenvale", "Tanaris",
  "Searing Gorge", "Badlands", "Felwood", "Duskwood", "Desolace" }

local function pick(t) return t[math.random(#t)] end

-- a zone's map id by its English name (the honeycomb's list), for the map's marks
local function mapId(name)
  for _, z in ipairs(DSD.Hex and DSD.Hex.zones or {}) do if z[2] == name then return z[1] end end
end

-- "you" and your alt in demo mode: made up too, nothing of your real characters shows
Demo.ME, Demo.ALT = "Aric Vale", "Bree Vale"

local function build()
  local me = Demo.ME
  local now = time()
  local d = { friends = {}, records = {}, chars = {}, best = {}, fbSeen = {}, runs = {}, liberated = {} }
  local c = { level = 38, xp = 41200, xpMax = 98000, class = "WARLOCK", race = "Human", ilvl = 41, hk = 312,
    guild = "Deal Some Death", mine = true, seen = now, ver = DSD.VERSION, falls = 2 }
  d.chars[me] = c
  d.chars[Demo.ALT] = { level = 24, xp = 12000, xpMax = 52000, class = "HUNTER", race = "Dwarf", ilvl = 25, hk = 41,
    mine = true, seen = now - 86400 * 2, ver = DSD.VERSION }

  local cast = { { name = me, class = c.class } }
  for i, f in ipairs(FRIENDS) do
    local online = i <= 4
    d.friends[f[1]:lower()] = { name = f[1], added = now - 86400 * 20, online = online,
      lastSeen = online and now or now - math.random(3600, 86400 * 2) }
    local lvl = math.random(31, 42)
    d.chars[f[1]] = { level = lvl, xp = math.random(1000, 90000), xpMax = 100000, class = f[2], race = f[3],
      ilvl = lvl + math.random(-3, 6), hk = math.random(60, 900), guild = i % 2 == 0 and "Deal Some Death" or nil,
      ver = DSD.VERSION, seen = now, color = (i % #DSD.MAP_COLORS) + 1, falls = math.random(0, 4) }
    cast[#cast + 1] = { name = f[1], class = f[2], level = lvl }
  end
  cast[#cast + 1] = { name = Demo.ALT, class = "HUNTER", level = 24, alt = true }

  -- each character's fights over the last 12 days, in time order so streaks and multi-kills add up
  local today = date("*t", now)
  local midnight = time({ year = today.year, month = today.month, day = today.day, hour = 0 })
  local seq = {}
  for _, who in ipairs(cast) do
    local events = {}
    for back = 11, 0, -1 do
      if back == 0 or math.random() < 0.7 then
        local base = midnight - back * 86400
        local latest = back == 0 and math.max(now - 600, base + 60) or base + 86000
        local n = math.random(back == 0 and 2 or 0, who.name == me and 9 or 6)
        local t = back == 0 and math.random(math.max(base, latest - 6 * 3600), latest)
          or base + math.random(10 * 3600, 21 * 3600)
        for i = 1, n do
          if t > latest then break end
          local r = math.random()
          local kind = r < 0.6 and "K" or r < 0.8 and "A" or "D"
          if back == 0 and i == 1 then kind = "K" end   -- today always has a first blood
          events[#events + 1] = { t = t, kind = kind }
          t = t + (math.random() < 0.3 and math.random(4, 15) or math.random(300, 5400))
        end
      end
    end
    local st, mk, lastK = 0, 0, nil
    for _, e in ipairs(events) do
      seq[who.name] = (seq[who.name] or 0) + 1
      local foe = pick(ENEMIES)
      -- most fights in a few home zones, so the map has owners
      local zn = math.random() < 0.6 and ZONES[((#who.name + seq[who.name] % 3) % #ZONES) + 1] or pick(ZONES)
      local ml = (d.chars[who.name] or {}).level or who.level or c.level
      local rec = { id = who.name .. "-" .. seq[who.name], who = who.name, kind = e.kind, t = e.t,
        foe = foe[1], fc = foe[2], fl = math.max(1, ml + math.random(-11, 6)), fr = foe[3], z = zn,
        m = mapId(zn), x = math.random(150, 850), y = math.random(150, 850), ml = ml,
        allies = {}, enemies = { foe[1] }, info = {} }
      rec.info[foe[1]] = { c = foe[2], l = rec.fl }
      if math.random() < 0.45 then
        for _ = 1, math.random(1, 3) do
          local a = pick(cast)
          if a.name ~= who.name and not a.alt and not (who.alt and a.name == me) and not rec.info[a.name] then
            rec.allies[#rec.allies + 1] = a.name
            rec.info[a.name] = { c = a.class, l = a.level or c.level }
          end
        end
        for _ = 1, math.random(0, 4) do
          local x = pick(ENEMIES)
          if not rec.info[x[1]] then
            rec.enemies[#rec.enemies + 1] = x[1]
            rec.info[x[1]] = { c = x[2], l = math.random(30, 44) }
          end
        end
      end
      rec.rumble = (#rec.allies > 0 or #rec.enemies > 1) or nil
      if who.name == me and rec.allies[1] and e.kind == "K" then rec.tm = rec.allies[1] end
      if e.kind == "K" then
        st = st + 1
        mk = (lastK and e.t - lastK <= 18) and mk + 1 or 1
        lastK = e.t
        rec.st, rec.mk = st, mk
        if st > (d.best[who.name] or 0) then d.best[who.name] = st end
      elseif e.kind == "A" then
        local by = pick(cast)
        rec.by = (by.name ~= who.name and not by.alt) and by.name or nil
      else
        st, lastK = 0, nil
      end
      if who.name ~= me then rec.via = nil end
      d.records[rec.id] = rec
    end
  end
  d.fbSeen[Core.today()] = true
  return d
end

local function swapIn()
  if Demo.swapped then return end
  for _, k in ipairs(FIELDS) do real[k] = DSDDB[k] DSDDB[k] = fake[k] end
  Demo.swapped = true
  if DSD.Stats then DSD.Stats.invalidate() end
end

local function swapOut()
  if not Demo.swapped then return end
  for _, k in ipairs(FIELDS) do fake[k] = DSDDB[k] DSDDB[k] = real[k] end
  Demo.swapped = false
  if DSD.Stats then DSD.Stats.invalidate() end
end

-- run fn on your real data (game events, sync), then show the demo again
function Demo.withReal(fn, ...)
  if not Demo.swapped then return pcall(fn, ...) end
  swapOut()
  local ok, err = pcall(fn, ...)
  swapIn()
  if DSD.UI and DSD.UI.refresh then pcall(DSD.UI.refresh) end
  return ok, err
end

function Demo.set(on)
  on = on and true or false
  if on == Demo.on then return end
  Demo.on = on
  if on then
    for _, k in ipairs(FIELDS) do real[k] = DSDDB[k] end
    Demo.me = Demo.ME
    fake = build()
    swapIn()
  else
    swapOut()
    fake = {}
  end
  if DSD.UI and DSD.UI.refresh then pcall(DSD.UI.refresh) end
end

-- the game writes DSDDB right after PLAYER_LOGOUT: put the real data back first
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:SetScript("OnEvent", function() swapOut() end)
