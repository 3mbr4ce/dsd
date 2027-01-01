-- DSD: Deal Some Death - the short page in the game's Options > AddOns list. Everything else is in DSD's own window:
-- the settings (/dsd > Settings) and the About page (Settings > About DSD, or /dsd about).
local ADDON, DSD = ...
local UI = DSD.UI
local L = function(...) return DSD.L(...) end

local Options = {}
DSD.Options = Options

local function closeGameOptions()
  if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() then
    if HideUIPanel then pcall(HideUIPanel, SettingsPanel) else SettingsPanel:Hide() end
  end
end

-- opens the About page in DSD's window
function Options.openAbout()
  closeGameOptions()
  UI.show(true)
  DSD.Settings.open("about")
end

local function build(panel)
  local icon = panel:CreateTexture(nil, "ARTWORK")
  icon:SetSize(64, 64)
  icon:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  icon:SetTexture(UI.MEDIA .. "Logo")
  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
  title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -2)
  title:SetText("DSD - " .. DSD.TAGLINE)
  panel.version = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  panel.version:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
  local wasd = panel:CreateTexture(nil, "ARTWORK")
  wasd:SetSize(16, 16)
  wasd:SetPoint("TOPLEFT", panel.version, "BOTTOMLEFT", 0, -5)
  wasd:SetTexture(UI.MEDIA .. "Suite\\WASD")
  panel.suite = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  panel.suite:SetPoint("LEFT", wasd, "RIGHT", 6, 0)
  panel.open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  panel.open:SetSize(200, 26)
  panel.open:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -18)
  panel.open:SetScript("OnClick", Options.openAbout)
end

function Options.register()
  if Options.category or not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
  local panel = CreateFrame("Frame")
  panel.name = "DSD"
  panel:Hide()
  panel:SetScript("OnShow", function(self)
    if not self.built then self.built = true build(self) end
    -- every time, so the page follows the language picked in DSD
    self.version:SetText(L("Version %s", DSD.VERSION) .. "  ·  /dsd")
    self.suite:SetText(DSD.Suite.text("partOf", DSD.lang()))
    self.open:SetText(L("Open the About page"))
  end)
  local category = Settings.RegisterCanvasLayoutCategory(panel, "DSD - Deal Some Death")
  Settings.RegisterAddOnCategory(category)
  Options.category, Options.panel = category, panel
end
