-- Runs the full add-on on a fake game API and checks what a player sees:
-- the text on the experience bars of the game.

local H = dofile("tests/helpers.lua")
local Fake = dofile("tests/fake_game.lua")
local eq = H.eq

--- Runs one case in a fresh game: installs the fake, loads the add-on, and
--- logs in with 54936 of 141200 experience.
local function Case(name, options, body)
  Fake.Install(options)
  Fake.xp, Fake.max = 54936, 141200
  local ok, message = xpcall(function()
    H.Load(H.TocFiles())
    Fake.Event("PLAYER_LOGIN")
    body()
  end, debug.traceback)
  Fake.Uninstall()
  if not ok then error(name .. ": " .. message, 0) end
end

Case("each experience bar shows the amounts and the percent from login, with no hover", {}, function()
  eq(Fake.Seen(Fake.bars[1]), "XP: 54936/141200 (38.9%)", "text on the bar of container 1")
  eq(Fake.Seen(Fake.bars[2]), "XP: 54936/141200 (38.9%)", "text on the bar of container 2")
  eq(#Fake.chat, 0, "chat lines")
end)

Case("the text is 1 unit below the middle of its bar", {}, function()
  for i, bar in ipairs(Fake.bars) do
    local points = bar.OverlayFrame.Text.points
    eq(#points, 1, "anchors of the text on bar " .. i)
    eq(points[1][1] .. " " .. points[1][3], "CENTER CENTER", "anchor")
    eq(points[1][2], bar.OverlayFrame, "the text is attached to")
    eq(points[1][4] .. "," .. points[1][5], "0,-1", "offset")
  end
end)

Case("the text follows your experience", {}, function()
  Fake.Gain(60000)
  eq(Fake.Seen(Fake.bars[1]), "XP: 60000/141200 (42.4%)", "text after a kill")
  Fake.Gain(1200, 150000)
  eq(Fake.Seen(Fake.bars[1]), "XP: 1200/150000 (0.8%)", "text after a new level")
  eq(Fake.Seen(Fake.bars[2]), "XP: 1200/150000 (0.8%)", "text on the second bar")
end)

Case("a hover changes nothing: there is one text, and it stays", {}, function()
  Fake.Hover(1, true)
  eq(Fake.Seen(Fake.bars[1]), "XP: 54936/141200 (38.9%)", "text during the hover")
  Fake.Hover(1, false)
  eq(Fake.Seen(Fake.bars[1]), "XP: 54936/141200 (38.9%)", "text after the hover")
  -- The add-on makes no text of its own: only the frame that waits for login.
  eq(Fake.created, 1, "frames the add-on made")
end)

Case("the other bars of the game keep their text and their hover", {}, function()
  Fake.reputation:SetBarText("Reputation 5/10")
  Fake.reputation:UpdateTextVisibility()
  eq(Fake.Seen(Fake.reputation), "", "reputation text with no hover")
  Fake.reputation.hovered = true
  Fake.reputation:UpdateTextVisibility()
  eq(Fake.Seen(Fake.reputation), "Reputation 5/10", "reputation text on hover")
end)

Case("at the level cap, with no experience to get, the text is empty", {}, function()
  Fake.Gain(0, 0)
  eq(Fake.Seen(Fake.bars[1]), "", "text")
end)

for what, options in pairs({
  ["no experience bar in the expected place"] = { noBars = true },
  ["experience bars with no text of their own"] = { noGameText = true },
}) do
  Case("a client with " .. what .. " gets one chat line and no error", options, function()
    eq(Fake.chat[1], "|cff66ccffTally|r: cannot find the experience bar of the game. No text is changed.", "chat")
    eq(#Fake.chat, 1, "chat lines")
  end)
end

Case("the add-on does no work that it does not need", {}, function()
  for _, widget in ipairs(Fake.widgets) do
    eq(widget.scripts.OnUpdate, nil, "OnUpdate script")
    eq(next(widget.events), nil, "registered events after login")
  end
end)
