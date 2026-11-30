# Tally

A World of Warcraft add-on for the **WoW Forever** client. It always shows your experience on the experience bar, with the percent.

```
XP: 54936/141200 (38.9%)
```

## What it does

- **Always on.** The text is on the experience bar at all times, not only on hover.
- **Percent.** The percent of the level is in parentheses, with one decimal. It is rounded down, so 99.99% does not show as 100%.
- **One text.** The add-on uses the game's own text on the bar. A hover changes nothing, and no second text shows.
- **On top.** The text is where the game puts it: above the bar, the rested part, and the dividers.

There are no options and no commands.

## Install

The add-on folder must have the name `Tally`.

### With the script (macOS, Linux)

```sh
curl -fsSL https://raw.githubusercontent.com/cody-dot-js/wow-forever-tally-addon/main/install.sh | sh
```

If the game is not in `/Applications/World of Warcraft`, clone the repository and give the path:

```sh
./install.sh "/path/to/World of Warcraft"
```

Run the script again to update.

### With git

macOS:

```sh
git clone https://github.com/cody-dot-js/wow-forever-tally-addon.git \
  "/Applications/World of Warcraft/_forever_/Interface/AddOns/Tally"
```

Windows (PowerShell):

```powershell
git clone https://github.com/cody-dot-js/wow-forever-tally-addon.git `
  "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\Tally"
```

To update, run `git pull` in that folder.

### By hand

1. On GitHub, select **Code**, then **Download ZIP**.
2. Extract the ZIP.
3. Rename the folder from `wow-forever-tally-addon-main` to `Tally`.
4. Move it into `World of Warcraft/_forever_/Interface/AddOns/`.

### Then

1. Start the game again. A `/reload` does not find a new add-on.
2. In the add-on list, enable **Tally**.

Coding agents: see [AGENTS.md](AGENTS.md).

## Limits

- **The game's bar only.** The text is on the experience bar of the game. An add-on that hides that bar hides the text too.
- **The experience bar only.** The reputation bar and the other bars keep their text and their hover.

## How it works

The game has a status bar manager with containers, and each container has one experience bar (`StatusTrackingBarManager.barContainers`). Each bar has a text of its own, which the game sets and shows on hover.

At login the add-on finds these bars and hooks two of their methods, `SetBarText` and `UpdateTextVisibility`. After the game sets the text or its visibility, the add-on puts its own text there and shows it. If the client does not have the bars there, the add-on prints one chat line and does nothing more.

| File | Purpose |
| --- | --- |
| `Tally.toc` | The add-on manifest. |
| `Core.lua` | The pure core: the text for two amounts. It does not touch the game API. |
| `Tally.lua` | The edges: finds the bars and hooks their text. |
| `tools/package.sh` | Builds and validates the release zip. |
| `tests/` | The tests. Not part of the release zip. |

The cost at run time is almost zero. The add-on makes no frame and no text of its own, and registers no event after login. It runs only when the game updates the text of the bar: on a change of experience and on a hover.

## Tests

```sh
luajit tests/run.lua
```

This needs [LuaJIT](https://luajit.org/) or Lua 5.1. There are two test files:

| File | What it proves |
| --- | --- |
| `tests/core_test.lua` | The text is correct, with the rounding and the amounts that are not valid. |
| `tests/addon_test.lua` | The full add-on runs on a fake game API (`tests/fake_game.lua`). The fake bar sets and hides its text as the game does. The test checks the text on each experience bar at login, after a kill, after a new level, and during and after a hover. |

The fake game API uses strict globals: a read or a write of an undefined global is an error. An unknown frame method is an error too.

The tests cannot prove that the real game has its bars in the expected place, or that the text looks correct. A check in the game is still necessary.

CI runs the tests and builds the release zip for each push.

## Release

```sh
tools/package.sh
```

This writes `dist/Tally-<version>.zip` from the last commit. The zip has one folder, `Tally`, with only the files the game needs. The script fails if the zip has an unexpected file, or if a file from `Tally.toc` is missing.

To publish a release, set `## Version:` in `Tally.toc`, commit, and push a tag `v<version>`. The release workflow runs the tests, builds the zip, and attaches it to a GitHub release.

## Design rules

- **Pure core, effects at the edges.** The text is a function of two numbers in `Core.lua`. `Tally.lua` calls it.
- **Reuse before you build.** The text is the game's own font string. The add-on makes none.
- **Derive, do not sync.** The add-on keeps no copy of your experience. It reads the game each time the game updates the bar.
- **Keep the hot path lean.** No events after login, no `OnUpdate`.
- **Validate at the boundary.** The game's bars and their parts are checked one time, at login. Amounts that are not valid give no text.
- **Write less code.** No libraries, no options, no saved variables, no slash command.
- **Prove it works.** Tests check what a player sees, and each test can fail.

## Legal

The code has the MIT license. World of Warcraft is the property of Blizzard Entertainment. This add-on is not affiliated with Blizzard Entertainment.
