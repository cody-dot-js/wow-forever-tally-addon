# Agent guide

Tally is a World of Warcraft add-on for the WoW Forever client (`_forever_`, interface 16001). [README.md](README.md) describes the features and the files.

## Install it for a user

1. Find the game folder. Defaults:
   - macOS: `/Applications/World of Warcraft`
   - Windows: `C:\Program Files (x86)\World of Warcraft`
   If it is not there, ask the user for the path. Do not search the full disk.
2. Make sure that `<game>/_forever_` exists. If it does not, stop and tell the user: this add-on is only for WoW Forever.
3. Look at `<game>/_forever_/Interface/AddOns/Tally`.
   - It does not exist: `git clone --depth 1 https://github.com/cody-dot-js/wow-forever-tally-addon.git "<game>/_forever_/Interface/AddOns/Tally"`
   - It is a git clone of this repository: `git -C "<that folder>" pull --ff-only`
   - It is something else: stop and ask the user. Do not delete it.
4. Make sure that `<game>/_forever_/Interface/AddOns/Tally/Tally.toc` exists. The folder name must be `Tally`.
5. Tell the user to start the game again and to enable **Tally** in the add-on list. A `/reload` does not find a new add-on. You cannot do this step.

On macOS and Linux, `./install.sh ["<game>"]` does steps 2 to 4.

Do not change other add-ons, the `WTF` folder, or game files.

## Change the code

Read [README.md](README.md) first: **How it works** and **Design rules**.

- Put logic in `Core.lua` as a pure function, and add its cases to `tests/core_test.lua`. `Tally.lua` only reads the game API and owns the lines of text.
- A change that a player sees gets a check in `tests/addon_test.lua`, through the fake game API. If the add-on calls a new game API, add it to `tests/fake_game.lua`.
- Run `luajit tests/run.lua` after each change. Each file must print `ok`.
- A new test must be able to fail: break the code, see the test fail, then restore the code.
- Keep the text a child of the game's bar, so the game shows and hides it. Do not add an `OnUpdate` script.
- Do not write to a field of a frame of the game. Only the alpha of the game's own text is set.
- A new add-on file goes in `Tally.toc` and in the file list in `tools/package.sh`. A new file that is not for the game goes in `.gitattributes`.
- Run `tools/package.sh` after a commit that adds or removes a file.
- You cannot run the game. Tell the user which behaviour is not tested in the game.
- Do not copy code from other add-ons.
- Do not push a tag or publish a release unless the user tells you to.
