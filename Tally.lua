-- Tally: the edges. Core.lua holds the text.
--
-- The game has one experience bar in each of its status bar containers, and
-- shows the one it needs. Each gets a line of text of its own, as a child of
-- the bar: the game then shows, hides, and moves the text with the bar. The
-- add-on runs only at login and when your experience changes.

local _, ns = ...
local Core = ns.Core

local lines = {}

local function Update()
  local text = Core.Text(UnitXP("player"), UnitXPMax("player"))
  for _, line in ipairs(lines) do
    line:SetText(text)
  end
end

--- The experience bars of the game, or an empty list if this client does not
--- have them in the expected place.
local function ExperienceBars()
  local bars = {}
  local manager, info = StatusTrackingBarManager, StatusTrackingBarInfo
  local index = type(info) == "table" and type(info.BarsEnum) == "table" and info.BarsEnum.Experience
  for _, container in ipairs(type(manager) == "table" and manager.barContainers or {}) do
    local bar = type(container) == "table" and type(container.bars) == "table" and container.bars[index]
    if type(bar) == "table" and bar.GetFrameLevel then bars[#bars + 1] = bar end
  end
  return bars
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" then
    self:UnregisterEvent(event)
    for _, bar in ipairs(ExperienceBars()) do
      local holder = CreateFrame("Frame", nil, bar)
      holder:SetAllPoints(bar)
      holder:SetFrameLevel(bar:GetFrameLevel() + 10) -- above the fill and the border
      -- The font of the game's status bar text, if this client has it.
      local line = holder:CreateFontString(nil, "OVERLAY", TextStatusBarText and "TextStatusBarText" or "GameFontHighlightSmall")
      line:SetPoint("CENTER", holder, "CENTER", 0, 0)
      lines[#lines + 1] = line
      -- The game shows its own text on hover, in the same place. Make it
      -- invisible, so the two texts do not mix.
      local own = type(bar.OverlayFrame) == "table" and bar.OverlayFrame.Text
      if type(own) == "table" and own.SetAlpha then own:SetAlpha(0) end
    end
    if #lines == 0 then
      print("|cff66ccffTally|r: cannot find the experience bar of the game. No text is shown.")
      return
    end
    self:RegisterEvent("PLAYER_XP_UPDATE")
    self:RegisterEvent("PLAYER_LEVEL_UP")
  end
  Update()
end)
