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

Case("each experience bar shows the amounts and the percent from login", {}, function()
  -- The text is a child of the bar, so the game shows and hides it with the bar.
  eq(Fake.Texts(1), "XP: 54936/141200 (38.9%)", "text on the bar of container 1")
  eq(Fake.Texts(2), "XP: 54936/141200 (38.9%)", "text on the bar of container 2")
  eq(#Fake.chat, 0, "chat lines")
end)

Case("the text follows your experience", {}, function()
  Fake.Gain(60000)
  eq(Fake.Texts(1), "XP: 60000/141200 (42.4%)", "text after a kill")
  -- A new level: the game sends the level event, then the new amounts.
  Fake.xp, Fake.max = 1200, 150000
  Fake.Event("PLAYER_LEVEL_UP")
  eq(Fake.Texts(1), "XP: 1200/150000 (0.8%)", "text after a new level")
  eq(Fake.Texts(2), "XP: 1200/150000 (0.8%)", "text on the second bar")
end)

Case("the game's own text on the bar is made invisible", {}, function()
  eq(Fake.bars[1].OverlayFrame.Text.alpha, 0, "alpha of the game text on bar 1")
  eq(Fake.bars[2].OverlayFrame.Text.alpha, 0, "alpha of the game text on bar 2")
end)

Case("a bar with no text of its own still gets the text", { noGameText = true }, function()
  eq(Fake.Texts(1), "XP: 54936/141200 (38.9%)", "text")
end)

Case("the text has the font of the game's status bar text", {}, function()
  eq(Fake.Lines(1)[1].font, "TextStatusBarText", "font")
end)

Case("a client with no status bar font gets a font that each client has", { noStatusFont = true }, function()
  eq(Fake.Lines(1)[1].font, "GameFontHighlightSmall", "font")
  eq(Fake.Texts(1), "XP: 54936/141200 (38.9%)", "text")
end)

Case("at the level cap, with no experience to get, the text is empty", {}, function()
  Fake.Gain(0, 0)
  eq(Fake.Texts(1), "", "text")
end)

Case("a client with no experience bar in the expected place gets one chat line and no error", { noBars = true }, function()
  eq(Fake.chat[1], "|cff66ccffTally|r: cannot find the experience bar of the game. No text is shown.", "chat")
  eq(#Fake.chat, 1, "chat lines")
  eq(Fake.Event("PLAYER_XP_UPDATE"), 0, "frames that still listen for experience")
end)

Case("the add-on does no work that it does not need", {}, function()
  for _, widget in ipairs(Fake.widgets) do
    eq(widget.scripts.OnUpdate, nil, "OnUpdate script")
  end
  eq(Fake.Event("PLAYER_LOGIN"), 0, "frames that still listen for login")
end)
