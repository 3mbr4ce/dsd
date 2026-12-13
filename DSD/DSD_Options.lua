-- DSD: Deal Some Death - a page in the game's Options > AddOns list: open DSD, About, links.
-- DSD's own settings live in its window (/dsd > Settings); this page only points there.
local ADDON, DSD = ...
local UI = DSD.UI

local Options = {}
DSD.Options = Options

Options.ABOUT_TEXT = "Hey, I'm 3mbr4ce. Right now I spend most of my time in WoW Forever. I'm a pretty casual player, "
  .. "but I know the game, my class and addons really well.\n\n"
  .. "DSD started with a simple wish: out in the world, my friends and I wanted to know who is really dealing some "
  .. "death. It keeps your kills, deaths and assists, shares them with your friends without a guild, and calls out "
  .. "your streaks like an arena announcer.\n\n"
  .. "I build my addons for the way I play (DWD for grinding, AWA for mining and herbalism) and figured some of you "
  .. "might enjoy them too. Everything is free to use. If DSD makes your world PvP a little more fun, feel free to "
  .. "buy me a coffee (link on my Linktree). No obligation at all, I'm glad you're here either way."

Options.LINKS = {
  { "DSD on GitHub", "https://github.com/3mbr4ce/dsd" },
  { "YouTube", "https://www.youtube.com/@3mbr4ce" },
  { "Twitch", "https://www.twitch.tv/3mbr4ce" },
  { "Linktree", "https://linktr.ee/3mbr4ce" },
  { "AWA (CurseForge)", "https://www.curseforge.com/wow/addons/awa-azeroth-weighing-assay" },
}

-- read-only text field: the link can be selected and copied with Ctrl+C
local function linkBox(parent, url)
  local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  eb:SetSize(360, 20)
  eb:SetAutoFocus(false)
  eb:SetText(url)
  eb:SetCursorPosition(0)
  eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(url) self:HighlightText() end end)
  eb:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  return eb
end

local function closeGameOptions()
  if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() then
    if HideUIPanel then pcall(HideUIPanel, SettingsPanel) else SettingsPanel:Hide() end
  end
end

local function build(panel)
  local icon = panel:CreateTexture(nil, "ARTWORK")
  icon:SetSize(64, 64)
  icon:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  icon:SetTexture(UI.MEDIA .. "Logo")
  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
  title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -6)
  title:SetText("DSD — " .. DSD.TAGLINE)
  local version = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  version:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  version:SetText("Version " .. DSD.VERSION .. "  ·  by 3mbr4ce  ·  /dsd")
  local note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  note:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -14)
  note:SetWidth(560)
  note:SetJustifyH("LEFT")
  note:SetText("World PvP tracker: your kills, deaths and assists, rumbles, a kill-streak announcer and your "
    .. "friends' kills. All settings are in DSD's own window.")

  local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  open:SetSize(200, 26)
  open:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -14)
  open:SetText("Open DSD settings")
  open:SetScript("OnClick", function()
    closeGameOptions()
    UI.show(true)
    UI.selectTab("settings")
  end)
  local dash = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  dash:SetSize(170, 26)
  dash:SetPoint("LEFT", open, "RIGHT", 8, 0)
  dash:SetText("Open dashboard")
  dash:SetScript("OnClick", function()
    closeGameOptions()
    UI.show(true)
    UI.selectTab("dashboard")
  end)

  local aboutHead = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  aboutHead:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -24)
  aboutHead:SetText("About")
  local about = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  about:SetPoint("TOPLEFT", aboutHead, "BOTTOMLEFT", 0, -8)
  about:SetWidth(580)
  about:SetJustifyH("LEFT")
  if about.SetSpacing then about:SetSpacing(2) end
  about:SetText(Options.ABOUT_TEXT)

  local prev = about
  for i, link in ipairs(Options.LINKS) do
    local lab = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    lab:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, i == 1 and -16 or -8)
    lab:SetWidth(140)
    lab:SetJustifyH("LEFT")
    lab:SetText(link[1])
    local eb = linkBox(panel, link[2])
    eb:SetPoint("LEFT", lab, "RIGHT", 10, 0)
    prev = lab
  end
  local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  hint:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -10)
  hint:SetText("Click a link and press Ctrl+C to copy it.")
  local credit = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  credit:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -10)
  credit:SetWidth(580)
  credit:SetJustifyH("LEFT")
  credit:SetText("Popup effects and effect sounds: Grudgekeeper by vebjorn (MIT licence).")
end

function Options.register()
  if Options.category or not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
  local panel = CreateFrame("Frame")
  panel.name = "DSD"
  panel:Hide()
  panel:SetScript("OnShow", function(self)
    if not self.built then self.built = true build(self) end
  end)
  local category = Settings.RegisterCanvasLayoutCategory(panel, "DSD - Deal Some Death")
  Settings.RegisterAddOnCategory(category)
  Options.category, Options.panel = category, panel
end

-- opens this page in the game's Options (used by /dsd about)
function Options.open()
  if Options.category and Settings and Settings.OpenToCategory then
    pcall(Settings.OpenToCategory, Options.category:GetID())
  end
end
