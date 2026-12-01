<p align="center">
  <img src="docs/curseforge/avatar.png" width="128" alt="Know Your Enemy">
</p>

<h1 align="center">Know Your Enemy</h1>

<p align="center">
  <b>Remember every player who crossed you.</b><br>
  A journal of your sworn enemies for <b>WoW Forever</b>: it warns you when they are near,<br>
  counts who killed whom, keeps your notes on them, and shares the list with friends.
</p>

<p align="center">
  <a href="https://www.curseforge.com/projects/1837494">CurseForge</a> ·
  <a href="https://github.com/ReaziS/EnemyTracker/releases">Releases</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="docs/TECHNICAL.md">Technical notes</a>
</p>

*Formerly Enemy Tracker. Your lists and settings carry over.*

## What it does

- **Warns you when they are near.** A listed player comes into view, and you get a parchment notice sealed in red wax, with a sound. Click the notice to target them.
- **Counts who killed whom.** Kills each way for every player, without the combat log.
- **Keeps your notes.** One description per player ("heals the enemy at the bridge"), shown in a corner note when they turn up.
- **Knows them on sight.** Race portrait, faction, level, class and guild, remembered whenever you see them; a flag over their nameplate, and a red flag before their chat messages.
- **Shows who is around.** A small counter: how many of them are nearby right now, and who.
- **Shares lists with friends.** Create a group, give its ID to people you trust, and your lists pool together. No server, no extra programs: the addon uses a hidden in-game channel.
- **English and Russian.**

## Screenshots

<p align="center">
  <img src="docs/screenshots/journal.jpg" width="49%" alt="The journal: a player's page with race portrait, faction, level, class and the note">
  <img src="docs/screenshots/journal-own-faction.jpg" width="49%" alt="The journal list: race portraits with faction emblems and class icons, notes under the names">
</p>
<p align="center"><sub>The journal: your list on the left, the selected player's page on the right, the nearby counter at the top.</sub></p>

## Install

- **CurseForge app:** search for *Know Your Enemy* (WoW Forever).
- **By hand:** download the zip from [Releases](https://github.com/ReaziS/EnemyTracker/releases) and unpack the `EnemyTracker` folder into `World of Warcraft/_forever_/Interface/AddOns/`.

Turn on **enemy nameplates** (`V`): they are how the addon sees players around you.

## Getting started

1. Open the journal with the **seal button** by the minimap, or `/et`.
2. Add a player: target them and press **Add enemy**, type their full name (`First Surname`), or right-click their portrait or their name in chat.
3. Select a player in the list to see their page: portrait, what you know about them, kills, and your note.
4. Test the alert with `/et test`. Move it with `/et unlock` and `/et lock`.

## Commands

| Command | What it does |
|---|---|
| `/et` | Open or close the journal |
| `/et add First Surname` | Add a player (no name: your target) |
| `/et remove First Surname` | Remove a player and their stats |
| `/et note First Surname text` | Set the description (no text clears it) |
| `/et clear First Surname` | Reset their kill stats |
| `/et list` | Print your list |
| `/et group` | Open the groups window |
| `/et group create` / `join ID` / `leave ID` | Create, join or leave a shared group |
| `/et on` / `off` | Turn scanning on or off |
| `/et unlock` / `lock` / `resetpos` | Move the alerts and the counter, or put them back |
| `/et test` | Show a test alert |
| `/et options` | Open the settings |
| `/et lang auto` / `en` / `ru` | Addon language |

## Settings

Esc > Options > AddOns > **Know Your Enemy** (or right-click the seal button). Everything applies at once:

- who raises alerts: enemies only (default), everyone, or nobody;
- alert size, how long alerts stay, sound and sound channel;
- the corner note with the description: on/off, corner, size, time;
- the nearby counter, flags in chat and on nameplates, the minimap button;
- which sources detect players (group targets, combat log);
- **Old interface**: the earlier flat dark windows instead of the journal.

## Shared groups

A group pools the lists of everyone in it; you can be in up to three.

- **Create** a group in the groups window and give its ID (`ET-XXXX-XXXX-XXXX`) to your friends; they **join** with it. At least one member must be online to join.
- Shared players are watched for like your own: alerts, notes, flags. In the journal they are marked *from a group*, and **Add to my list** copies one into yours.
- What is shared: name, faction, description, and what the player looks like (race, class, level) so everyone sees their portrait. Kills, "last seen" and guild stay yours.
- Only the member who added a player can remove them from the group.
- Anyone with the ID can read and edit the group, so share it only with people you trust. Descriptions reach the whole group: keep them about play, with no insults or personal details (swear words are masked).

## Good to know

- The addon only sees what the game client shows: players in nameplate range, your target, mouseover, your group and their targets. There is no zone-wide scan.
- Targeting needs your click (WoW does not let addons target on their own), and secure buttons cannot change in combat: a notice raised in combat can be clicked after the fight.
- Kills are counted from your killing blows and from the game's death recap; a killer you did not see this session does not count.
- More detail on how detection, groups and statistics work: [docs/TECHNICAL.md](docs/TECHNICAL.md).

## For developers

- Tests: `luajit tests/run_tests.lua` (a mock of the Forever client API, LuaJIT).
- Textures: `tools/textures/make.ps1` cuts `Media/*.tga` and the icon from the art in `art/`.
- Releases: push a tag `v<version>`; the workflow builds the zip and uploads it to GitHub and CurseForge. See [docs/TECHNICAL.md](docs/TECHNICAL.md#releases).

## License

[MIT](LICENSE)
