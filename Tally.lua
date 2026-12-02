-- Tally: the edges. Core.lua holds the text.
--
-- The game has one experience bar in each of its status bar containers. Each
-- bar has its own text, which the game shows on hover. This add-on uses that
-- text: it adds the percent to it and keeps it shown. There is thus one text,
-- in the game's font and place, above the bar and its dividers.
--
-- The add-on runs after the game sets the text or its visibility, and at no
-- other time. It registers no event after login.

local _, ns = ...
local Core = ns.Core

-- The game puts the text 1 unit above the middle of the bar, which looks too
-- high. This offset from the middle looks centred.
local OFFSET_Y = -1

--- Runs after the game sets the text of a bar, or shows or hides it.
local function Apply(bar)
  local text = bar.OverlayFrame.Text
  text:SetText(Core.Text(UnitXP("player"), UnitXPMax("player")))
  text:Show()
end

--- The experience bars of the game that have the parts this add-on uses, or
--- an empty list if this client does not have them in the expected place.
local function ExperienceBars()
  local bars = {}
  local manager, info = StatusTrackingBarManager, StatusTrackingBarInfo
  local index = type(info) == "table" and type(info.BarsEnum) == "table" and info.BarsEnum.Experience
  for _, container in ipairs(type(manager) == "table" and manager.barContainers or {}) do
    local bar = type(container) == "table" and type(container.bars) == "table" and container.bars[index]
    local overlay = type(bar) == "table" and bar.OverlayFrame
    if type(overlay) == "table" and type(overlay.Text) == "table" and bar.SetBarText and bar.UpdateTextVisibility then
      bars[#bars + 1] = bar
    end
  end
  return bars
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
  self:UnregisterEvent(event)
  local bars = ExperienceBars()
  for _, bar in ipairs(bars) do
    hooksecurefunc(bar, "SetBarText", Apply)
    hooksecurefunc(bar, "UpdateTextVisibility", Apply)
    local text = bar.OverlayFrame.Text
    text:ClearAllPoints()
    text:SetPoint("CENTER", bar.OverlayFrame, "CENTER", 0, OFFSET_Y)
    Apply(bar)
  end
  if #bars == 0 then
    print("|cff66ccffTally|r: cannot find the experience bar of the game. No text is changed.")
  end
end)
