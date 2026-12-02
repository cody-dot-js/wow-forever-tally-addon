-- A small fake of the WoW API, enough to run the add-on outside the game.
-- It is the edge of the test. A test sets the experience of the player and
-- moves the cursor on and off the bar. The fake then does what the game's
-- experience bar does: it sets its own text, and shows it only on hover. A
-- test reads what a player would see: the text on the bar, if it is shown.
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
function methods:SetText(text) self.text = text end
function methods:Show() self.shown = true end
function methods:SetShown(shown) self.shown = shown end
function methods:ClearAllPoints() self.points = {} end
function methods:SetPoint(point, relativeTo, relativePoint, x, y)
  self.points[#self.points + 1] = { point, relativeTo, relativePoint, x, y }
end

function Fake.New(kind)
  local widget = { kind = kind, scripts = {}, events = {}, shown = false }
  Fake.widgets[#Fake.widgets + 1] = widget
  return setmetatable(widget, { __index = function(_, key)
    return methods[key] or error("unknown frame method: " .. tostring(key), 2)
  end })
end

--- A bar of the game, with the two methods of the game that set its text.
local function NewBar(options)
  local bar = Fake.New("StatusBar")
  rawset(bar, "hovered", false)
  rawset(bar, "OverlayFrame", not options.noGameText and { Text = Fake.New("FontString") } or false)
  rawset(bar, "SetBarText", function(self, text) self.OverlayFrame.Text:SetText(text) end)
  rawset(bar, "UpdateTextVisibility", function(self) self.OverlayFrame.Text:SetShown(self.hovered) end)
  return bar
end

--- Installs the fake API as globals. Options: `noBars` (the client does not
--- have the experience bars in the expected place), `noGameText` (the bars
--- have no text of their own).
function Fake.Install(options)
  Fake.widgets, Fake.chat = {}, {}
  Fake.xp, Fake.max = 0, 0
  Fake.bars = {}      -- the experience bar of each container
  Fake.created = 0    -- frames the add-on made

  local containers = {}
  for i = 1, 2 do
    Fake.bars[i] = NewBar(options)
    containers[i] = { bars = { [1] = NewBar(options), [EXPERIENCE] = Fake.bars[i] } }
  end
  Fake.reputation = containers[1].bars[1]

  local globals = {
    StatusTrackingBarManager = { barContainers = not options.noBars and containers or nil },
    StatusTrackingBarInfo = { BarsEnum = { Reputation = 1, Experience = EXPERIENCE } },
    CreateFrame = function(kind)
      Fake.created = Fake.created + 1
      return Fake.New(kind)
    end,
    hooksecurefunc = function(object, method, hook)
      local original = assert(rawget(object, method), "no method to hook: " .. method)
      rawset(object, method, function(...)
        original(...)
        hook(...)
      end)
    end,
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
    __index = function(_, key) error("read of an undefined global: " .. tostring(key), 2) end,
    __newindex = function(_, key) error("write of an unexpected global: " .. tostring(key), 2) end,
  })
end

--- Removes the strict mode, for the next test.
function Fake.Uninstall()
  setmetatable(_G, nil)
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

--- Sets the experience of the player. The game then sets the text of each
--- experience bar, in its own format.
function Fake.Gain(xp, max)
  Fake.xp, Fake.max = xp, max or Fake.max
  for _, bar in ipairs(Fake.bars) do
    bar:SetBarText(("XP: %d/%d"):format(Fake.xp, Fake.max))
  end
end

--- Moves the cursor onto the experience bar `i`, or off it. The game sets
--- the text again on hover, and shows the text only during the hover.
function Fake.Hover(i, hovered)
  local bar = Fake.bars[i]
  bar.hovered = hovered
  if hovered then bar:SetBarText(("XP: %d/%d"):format(Fake.xp, Fake.max)) end
  bar:UpdateTextVisibility()
end

--- The text that a player sees on a bar: empty if the text is not shown.
function Fake.Seen(bar)
  local text = bar.OverlayFrame.Text
  return text.shown and text.text or ""
end

return Fake
