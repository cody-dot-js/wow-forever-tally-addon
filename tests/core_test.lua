-- The pure function of Core.lua.

local H = dofile("tests/helpers.lua")
local eq = H.eq
local Core = H.Load({ "Core.lua" }).Core

eq(Core.Text(54936, 141200), "XP: 54936/141200 (38.9%)", "the example")
eq(Core.Text(0, 400), "XP: 0/400 (0.0%)", "no experience")
eq(Core.Text(200, 400), "XP: 200/400 (50.0%)", "half")
-- The percent is rounded down: 99.99% is not 100%.
eq(Core.Text(141199, 141200), "XP: 141199/141200 (99.9%)", "one point from the level")
eq(Core.Text(141200, 141200), "XP: 141200/141200 (100.0%)", "the full amount")
eq(Core.Text(1, 141200), "XP: 1/141200 (0.0%)", "one point")
-- Amounts that are not valid give no text.
eq(Core.Text(0, 0), "", "no maximum, as at the level cap")
eq(Core.Text(nil, 400), "", "no amount")
eq(Core.Text(10, nil), "", "no maximum value")
