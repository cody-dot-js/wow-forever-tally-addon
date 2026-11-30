-- Tally: the pure core.
--
-- The function here gives the same result for the same arguments. It does not
-- read the game API or a frame, so tests/core_test.lua can call it without
-- the game. Tally.lua holds all effects.

local _, ns = ...

local Core = {}
ns.Core = Core

--- The text on the experience bar: `XP: 54936/141200 (38.9%)`. The percent is
--- rounded down, so it shows 100.0% only at the full amount. With no valid
--- amounts, the text is empty.
function Core.Text(xp, max)
  if type(xp) ~= "number" or type(max) ~= "number" or max <= 0 then return "" end
  return ("XP: %d/%d (%.1f%%)"):format(xp, max, math.floor(xp * 1000 / max) / 10)
end
