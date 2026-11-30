-- A small fake of the WoW API, enough to run the add-on outside the game.
-- It is the edge of the test. A test sets the experience of the player and
-- reads what a player would see: the text on each experience bar of the game.
--
-- Strict globals are on while the add-on runs: a read or a write of a global
-- that the fake does not define is an error. A frame method that the fake
-- does not know is an error too. This catches a leaked local and a wrong API
-- name on each path the tests run.

local Fake = {}
Fake.realPrint = print

local EXPERIENCE = 4 -- the index of the experience bar in a container

local methods = {}
function methods:SetScript(what, fn) self.scripts[what] = fn end
function methods:RegisterEvent(event) self.events[event] = true end
function methods:UnregisterEvent(event) self.events[event] = nil end
function methods:GetFrameLevel() return 1 end
function methods:SetText(text) self.text = text end
function methods:SetAlpha(alpha) self.alpha = alpha end
function methods:CreateFontString(_, _, font)
  -- A font that the client does not have is an error in the game.
  assert(rawget(_G, font) ~= nil, "unknown font: " .. tostring(font))
  local widget = Fake.New("FontString", self)
  widget.font = font
  return widget
end
function methods:SetPoint(point, relativeTo) self.point, self.relativeTo = point, relativeTo end
-- Layout calls have no result that a test reads.
for _, name in ipairs({ "SetAllPoints", "SetFrameLevel" }) do
  methods[name] = function() end
end

function Fake.New(kind, parent)
  local widget = { kind = kind, parent = parent or false, scripts = {}, events = {}, alpha = 1 }
  Fake.widgets[#Fake.widgets + 1] = widget
  return setmetatable(widget, { __index = function(_, key)
    return methods[key] or error("unknown frame method: " .. tostring(key), 2)
  end })
end

--- Installs the fake API as globals. Options: `noBars` (the client does not
--- have the experience bars in the expected place), `noGameText` (the bars
--- have no text of their own), `noStatusFont` (the client does not have the
--- font of the status bar text).
function Fake.Install(options)
  Fake.widgets, Fake.chat = {}, {}
  Fake.xp, Fake.max = 0, 0
  Fake.bars = {} -- the experience bar of each container

  local containers = {}
  for i = 1, 2 do
    local bar = Fake.New("StatusBar")
    rawset(bar, "OverlayFrame", not options.noGameText and { Text = Fake.New("FontString") } or false)
    Fake.bars[i] = bar
    containers[i] = { bars = { [1] = Fake.New("StatusBar"), [EXPERIENCE] = bar } }
  end

  local globals = {
    StatusTrackingBarManager = { barContainers = not options.noBars and containers or nil },
    StatusTrackingBarInfo = { BarsEnum = { Reputation = 1, Experience = EXPERIENCE } },
    TextStatusBarText = not options.noStatusFont and {} or nil,
    GameFontHighlightSmall = {},
    CreateFrame = function(kind, _, parent) return Fake.New(kind, parent) end,
    UnitXP = function(unit)
      assert(unit == "player")
      return Fake.xp
    end,
    UnitXPMax = function(unit)
      assert(unit == "player")
      return Fake.max
    end,
    print = function(text) Fake.chat[#Fake.chat + 1] = text end,
  }
  for key, value in pairs(globals) do
    rawset(_G, key, value)
  end
  setmetatable(_G, {
    __index = function(_, key)
      if key == "TextStatusBarText" then return nil end -- not in each client
      error("read of an undefined global: " .. tostring(key), 2)
    end,
    __newindex = function(_, key) error("write of an unexpected global: " .. tostring(key), 2) end,
  })
end

--- Removes the strict mode, for the next test.
function Fake.Uninstall()
  setmetatable(_G, nil)
  rawset(_G, "TextStatusBarText", nil) -- the next test can be a client without it
  print = Fake.realPrint
end

--- Sends a game event to each frame that registered it. Returns how many
--- frames got it.
function Fake.Event(event)
  local count = 0
  for _, widget in ipairs(Fake.widgets) do
    if widget.events[event] and widget.scripts.OnEvent then
      count = count + 1
      widget.scripts.OnEvent(widget, event)
    end
  end
  return count
end

--- Sets the experience of the player, as the game does on a kill or a quest.
function Fake.Gain(xp, max)
  Fake.xp, Fake.max = xp, max or Fake.max
  Fake.Event("PLAYER_XP_UPDATE")
end

--- The font strings that the add-on put on the experience bar `i`: each one
--- in a frame that is a child of the bar.
function Fake.Lines(i)
  local lines = {}
  for _, widget in ipairs(Fake.widgets) do
    if widget.kind == "FontString" and widget.parent and widget.parent.parent == Fake.bars[i] then
      lines[#lines + 1] = widget
    end
  end
  return lines
end

--- The texts on the experience bar `i`.
function Fake.Texts(i)
  local texts = {}
  for j, line in ipairs(Fake.Lines(i)) do texts[j] = line.text or "" end
  return table.concat(texts, " | ")
end

return Fake
