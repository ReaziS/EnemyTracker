# Know Your Enemy (WoW Forever)

*Formerly Enemy Tracker.* Addon for **WoW Forever (Camelot, interface 16001)**. You keep a personal blacklist of players. The addon detects them nearby using only data the client already provides, alerts you with a RareScanner-style toast and a sound, counts how many are nearby right now, and keeps kill statistics for each player. A minimap button opens the dashboard. Shared groups let friends pool their lists without any server.

**Status (v0.6.0):** checked against a mock of the Forever client API (`tests/`, run under LuaJIT). **Not yet verified in the WoW Forever client.** The spec says a feature isn't done until it's verified in the game, so use the in-game checklist below. Upgrading from v0.1.1 converts the saved data to schema 2; v0.1.1 cannot read it back.

## Install

From CurseForge (Forever flavor), or manually:

Copy the `EnemyTracker/` folder into `World of Warcraft/_forever_/Interface/AddOns/` (or whichever folder your Forever client uses for AddOns). Then enable it on the character select screen.

Turn on **enemy nameplates** (`V`, or Options > Interface > Names). Nameplates are the main detection source.

## Usage

| Command | Action |
|---|---|
| `/et add First Surname` | Add a player by full name (also `First-Surname`). If the client has not reported that player this session (nearby, group, chat), the addon warns and asks before adding |
| `/et add` | Add your current target (also `/et addtarget`) |
| Right-click a player | Add to / remove from Know Your Enemy. Works on unit frames, target frame, party/raid frames and names in chat |
| `/et remove First Surname` | Remove a player, after confirmation. Deletes their stats too |
| `/et clear First Surname` | Reset kill stats, after confirmation. The player stays in the list and "last seen" is kept |
| `/et note First Surname [text]` | Set the player's description (one per player, up to 200 characters); no text clears it. Also editable in the dashboard |
| `/et list` | Print the blacklist |
| `/et group` | Open the groups window (also the Groups button in the dashboard). Each group shows its connection state, how many players are on its shared list (listed) and how many members with the addon were heard from in the last 11 minutes (online; every online member checks in every 5 minutes). The dashboard also has a Group ID box with Join and Create group buttons |
| `/et group create` | Create a shared group and print its ID (`ET-XXXX-XXXX-XXXX`) |
| `/et group join ID`, `/et group leave ID` | Join or leave a group by ID (any case, dashes and spaces optional) |
| `/et group list` | Print your groups and their state |
| `/et group debug` | Print what is needed to find why groups do not connect: your realm and faction, each group's channel number and players in it, messages sent and received, the last send result |
| `/et show` | Open or close the dashboard (or left-click the minimap skull) |
| `/et on`, `/et off`, `/et toggle` | Turn scanning on or off. It's on by default |
| `/et unlock`, `/et lock` | Move the alert anchor and the counter |
| `/et resetpos` | Reset frame positions |
| `/et test` | Show a test alert |
| `/et options` | Open settings (or right-click the minimap button) |
| `/et lang auto`, `/et lang en`, `/et lang ru` | Addon language: as the game client, English or Russian (also in the options). Messages switch at once; the addon offers a reload so every window follows |
| `/et debug` | Toggle diagnostic logging |

Settings live under Esc > Options > AddOns > Know Your Enemy. Changes apply immediately and are saved.

## How it works

| Spec item | Implementation |
|---|---|
| Storage (§2.2) | `EnemyTrackerDB` (account-wide SavedVariables). Names are Forever full names, "First Surname" (each part 2-12 letters), read from both values `UnitName` returns. Keys are case-insensitive with spaces collapsed; `First-Surname` is read as the same name. Cyrillic and Latin-1 are lower-cased correctly. Duplicates are merged on load |
| Detection (§3.1) | Nameplates (`NAME_PLATE_UNIT_ADDED`, rechecked after 0.3 s because the unit can still be empty, plus a scan of `C_NamePlate.GetNamePlates`), target, target-of-target, mouseover, focus, focus-target, group and raid members and their targets (only when `UnitIsVisible`; a member changing target is checked at once via `UNIT_TARGET`) and nearby combat-log events where a player is the source or target |
| Frequency (§3.2) | Events, plus one 1-second `C_Timer` ticker. There's no `OnUpdate` scanning. Unit tokens are pre-built, so the ticker creates no new tables. Blacklist lookup is a single hash lookup |
| De-duplication | A player is counted once across all sources. They count as "lost" after 10 seconds without any source reporting them. If they reappear after that, it's a new detection with a new alert and sound. A shorter gap doesn't re-alert |
| Alerts (§4) | Up to 4 toasts stacked; further alerts queue. Each shows a title, the name and a ✕ button. If the same player reappears while their toast is still open, the toast pulses instead of duplicating. The sound is throttled to once every 2 seconds. Toasts auto-hide after 30 seconds by default (configurable; 0 = never). Option **Alert about**: *Enemies only* (default), *Everyone* or *Nobody*. With *Enemies only*, alerts, sound and the description note are for the opposing faction: blacklisted players of your own faction stay on the list and are still tracked (last seen, detections, nearby list, red flag) without an alert. An unknown faction counts as hostile, unless the client reports the player as friendly (`UnitIsFriend`). *Nobody* keeps tracking and flags but raises no alert at all |
| Click to target (§4) | See the limitations below. A secure macro button runs `/targetexact Name`. Right-clicking the toast closes it |
| Settings (§5) | Visual and sound on/off, alert size (0.5–2.0), sound choice (only sound kits the client defines), sound channel, test sound and test alert buttons, counter and minimap toggles, detection-source toggles, lock and reset position, debug |
| Position (§6) | Unlock mode shows a green drag handle, so normal clicks never drag. Positions are saved in UIParent units, so they survive changes to alert size, UI scale and resolution. Frames are clamped to the screen |
| Description note (plan §5) | When a blacklisted player who raises an alert (see **Alert about**) is detected and has a description, a small note shows it in a screen corner. Options: on/off, corner (bottom right/left, top right/left), size, display time (0 = until clicked), test button. Up to 3 notes stack; the oldest is replaced. Empty descriptions show nothing |
| Nameplate flag | A flag over the nameplate of every listed player (own or from a group), so they stand out in a crowd: red for the other faction, grey for your own. It follows nameplates as they come and go, and the list as it changes. Option: on/off. Nameplates the client keeps from addons (instances) get none |
| Level, class, guild | Each time a listed player (own or from a group) is seen, their level, class and guild are kept (`db.looks`, at most 3000 players). The dashboard and the nearby list show the name in its class colour, the dashboard adds the level (`??` for skull level), and its tooltip the class and guild. Hidden (secret) values are ignored, and a missing guild never erases a known one |
| Red flag (plan §4) | A red flag (`Media/Flag.tga`, generated by `tools/make_flag_tga.lua`) marks blacklisted players of **either** faction: in front of their chat messages (say, yell, emotes, whispers both ways, party, raid, instance, guild, channels) via `ChatFrame_AddMessageEventFilter`, and as a line in their unit tooltip. Hovering the chat flag, or the tooltip line, shows the description. Option: on/off. **Not yet:** party/raid frames and the player search (who) list; see limitations |
| Counter (§7) | "Nemeses nearby: N" counts unique blacklisted players detected right now. Clicking it opens a list of who, where they were seen (nameplate, your target, group...) and how long ago, with the description in the row's tooltip. **Clicking a name targets that player** through a secure `/targetexact Name` button over the row, like the toasts. In combat these buttons are hidden (secure frames cannot change in combat) and the list says targeting works again after combat. Up to 8 rows, then "+N more". It's hidden when the count is 0, unless frames are unlocked |
| Stats (§8) | Counts kills each way, last seen, date added and detection count, all starting from when the player was added. The kill rules are below |
| Dashboard (§9) | Opened from the minimap button (drag it around the minimap edge). Search by name, add by name or target, sortable columns, a virtual-scroll list (fine with hundreds of entries), clear stats or remove with confirmation, and a scanning toggle. Esc closes it |
| Shared groups | See the section below |
| Look | A bounty hunter's journal: windows bound in dark leather with a wax seal and a forged close button, parchment pages, leather and red-wax buttons in bronze frames. The dashboard lists players with their faction emblem, last seen and kills, and a warning sign while they are near; the page of the selected player shows their race portrait, faction, level, class and guild, kills each way and the note. Alerts are parchment notices sealed in red wax. Every piece is its own texture in `Media/`, cut from the pictures in `art/` by `tools/textures/make.ps1`. **Old interface** in the options brings back the flat dark windows after a reload; it will be dropped one day |
| Modules (§11) | `Core` (events, utilities), `Database`, `Detection`, `Stats`, `Sound`, `Notifications`, `DescriptionNote`, `Flags`, `Groups`, `GroupSync`, `SharedList`, `GroupsPanel`, `Counter`, `Dashboard`, `MinimapButton`, `Options`, `ContextMenu`, `Slash`, `Locale` (English and Russian, both complete; chosen in the options or with `/et lang`, default: the game client's language). All event handlers are wrapped in `pcall`, so one error doesn't break the addon |

## Shared groups

A group pools the lists of everyone in it. Create one, give its ID to people you trust, and each of them joins with that ID. You can be in up to 3 groups.

- **Joining checks the group.** The last character of an ID is a check character, so a typo is rejected at once. Since there is no server, a group exists only while someone is in it: after joining, the addon asks the channel who is there, and if no member answers within 15 seconds it prints "group not found: nobody from it is online" and leaves. So you can join only while at least one member is in the game.
- **No server.** Addons cannot reach the internet, and the project rules out companion programs. A group is a hidden in-game chat channel named after its ID (`ET` + 12 characters); members' addons exchange lists with addon messages on that channel. The channel is removed from every chat window, and groups are rejoined 10 seconds after login so General and Trade keep `/1` and `/2`.
- **What is shared:** the player's name, faction and description, who added the player to the group and when, who changed the record last and when. **Not shared:** kill statistics, last seen, detections. Kills and deaths count only for you. Swear words in descriptions (Russian and English) are masked with `*`, keeping the first letter, both when you save one and when one arrives from a group: group messages are logged by Blizzard like chat and can be reported.
- **No duplicates.** Records are keyed by name like your own list, so a player appears once however many members added them, and once across all your groups. Your own entry always wins; if your description is empty, the newest description a group has is shown.
- **Shared players are watched for like your own**: alerts and sound (opposing faction only), corner note, red flag, nearby counter. They are listed in the dashboard in blue, marked "from a group"; "Add to my list" copies one into your own list.
- **Sync.** Members compare a short digest of the group's list: when you connect, every 5 minutes, and in reply to a digest that differs from yours. Whoever holds records the other lacks sends them, whichever side asked first, so a newcomer with an empty list gets the whole list as soon as any member with it is online, without a reload. Every add, description change and removal is sent immediately. Each member keeps a copy, so the list survives while its authors are offline, but you only receive updates while at least one other member is online. Entries without a surname (left from old versions) are not shared; `/et group debug` counts them.
- **Logged messages.** Group messages go out with `SendAddonMessageLogged`, which Blizzard made for player-written text: if someone reports a description, support can see it. The dashboard reminds you to keep descriptions about in-game behaviour, with no insults or personal information.
- **Who removes a player:** only the member who added them to the group. Their removal removes the player for everyone. When anyone else removes them, they leave only that member's own list and show again as "from a group". Adding a player the group already has, or editing their description, never changes who added them. If two members added the same player before their lists met, the one who added them first keeps them. The tooltip in the dashboard shows who added a shared player.
- **Conflicts:** the latest change wins the content (faction, description). Your description is sent when you edit it, or if the group has none. Text is removed only when its writer clears it; adding a player again with an empty description keeps it.
- **Versions:** records are sent in a format older versions ignore (they still read the old one), so every member of a group needs the same version.
- **Protection** (there is no server to rate-limit, so each client protects itself): a per-sender message budget with a 5-minute mute for flooding, one full-list answer per member per minute, at most 2000 players per group, every field validated (name format, faction, time not in the future) and UI escape codes stripped from descriptions. Group creation is limited by the 3-group cap. IDs are random (about 59 bits), so they cannot be guessed, but **anyone who has the ID can read and edit the group**; there are no admins.

## Forever restrictions handling

Forever reportedly applies Retail's Midnight addon restrictions. That's a third-party report of a Blizzard developer-Discord remark, not an official post. The addon is defensive about this:

- **Combat log.** The addon tries to register `COMBAT_LOG_EVENT_UNFILTERED` once, as a detection source only. If the client refuses:
  - the combat-log detection source switches off and the options say so;
  - kill statistics are unaffected: they use `PARTY_KILL` and the death recap.

  It never tries to read the combat log any other way, such as by parsing the chat tab. `PLAYER_DEAD` is registered separately.
- **Hidden ("secret") values.** Every unit read goes through `ET.PlayerName()`, which treats secret values from `UnitExists`, `UnitIsPlayer` or `UnitName` as "no data" (using `issecretvalue` when the client has it). Hidden names are never compared or stored. Combat-log events with secret GUIDs or flags are skipped.
- **Scan ticker.** The 1-second scan catches its own errors. An unexpected client value logs one debug line instead of producing an error popup every second.

The ban-risk review found no feature that breaks Blizzard's published addon policy or EULA. Everything uses the standard addon API, and the targeting needs your click. Only shared groups send data, and only to members of your groups, using standard addon messages on a chat channel.

## Research findings and limitations (§12)

Interface number, Lua version and menu API come from other Forever addons' public sources (TOC `16001`, Lua 5.1, `Menu.ModifyMenu`). The targeting finding comes from RareScanner's release notes.

1. **No programmatic targeting.** `TargetUnit()` is gone from current Classic-family clients (removed after 1.15.7), and addons can't target from their own code. So each toast has a **secure overlay button** whose click runs `/targetexact Name`. Secure frames can't be shown, hidden or reconfigured during combat. So:
   - When combat starts, the overlays are detached.
   - Alerts raised during combat still appear and play the sound, with the hint *"In combat: click after combat to target"*.
   - The overlays reattach when combat ends.
   - Targeting only works if the player is within the client's targeting range.
2. **"They killed me"** (no combat log on Forever). On `PLAYER_DEAD` the game's death recap is read; its id comes in the "You died" system message. The killing blow (the hit with overkill, else the first one) names the killer. It counts only when:
   - you died in a fight (or within 5 seconds of one ending): out of a fight the recap can still hold an old fight's hits;
   - the killer is a player you saw this session, by GUID, or by name (the recap may leave the surname off; a first name several players share counts for nobody).

   Two deaths to the same player within 30 minutes, who is not on your list, bring up a question whether to add them (once per player per session). Mobs, pets and guards never count.
3. **"I killed them"** counts `PARTY_KILL` events (attacker GUID, victim GUID) where the attacker is you or your pet, and the victim is a listed player you saw. Not verified in the game: that Forever fires `PARTY_KILL` with these arguments, and that recap hits carry a readable `sourceGUID` (without one, the name is used).
4. **Sound volume.** WoW can't set the volume of a single sound. Instead of a fake slider, there's a **sound channel** choice. The options panel shows that channel's current effective volume, which you change in the game's sound settings.
5. **Minimap.** Ordinary players don't show on the minimap in a way addons can read, and Classic-family clients don't have vignettes. So the minimap isn't a detection source.
6. **Range.** Detection is limited to what the client reports: nameplate range (the `nameplateMaxDistance` setting), your target, mouseover, group targets and combat-log range. The addon never claims full-zone coverage. There's no world scan and no workaround for client limits.
7. **Right-click menu.** This uses `Menu.ModifyMenu`. If a client doesn't have it, the menu entry is skipped and `/et add` (target) is the fallback. The legacy `UnitPopup` hooks aren't used, because they taint the menu.
8. **Adding your current target** detects them right away, if they're in range, so you get an alert immediately. That's expected.
9. Scope: data is shared across your account. Statistics count kills by whichever of your characters is logged in.
10. **Red flag coverage.** Chat and unit tooltips use documented, taint-free hooks. Party/raid frames and the who list are Blizzard frames whose name text is (or may be) a hidden value on Forever; changing them needs in-game verification first, so they are not flagged yet. The chat flag is an `addon:` hyperlink; if a Forever build does not support that link type, clicking it may do nothing.
11. **Checking that a typed name exists.** Forever has no global player search, and `/who` only lists players of your own faction, so enemies cannot be looked up. A typed name is confirmed only if the client reported that player during this session (units, nameplates, group, chat authors); otherwise the addon asks before adding it. Adding your target or from the right-click menu needs no check.
12. **Shared groups are unverified on Forever.** They rely on `JoinTemporaryChannel` and `C_ChatInfo.SendAddonMessageLogged` (falling back to `SendAddonMessage`) on a `CHANNEL`, which exist in the Forever API dump, but the channel's arguments in `CHAT_MSG_ADDON` and the server's throttling have not been observed in game. Sending waits only while `InChatMessagingLockdown` is true. `AreOutgoingAddonChatMessagesRestricted` is ignored: on Forever it stays true while messages go through. A message the server refuses for flooding or lockdown (results 3, 8, 11) stays in the queue and is retried. Messages are paced under the per-prefix limit (a burst of 8, then 0.9 per second), and a change you just made goes ahead of a whole-list upload. If the client has no free chat channel slot, joining fails with a message.

## Tests

Requires [LuaJIT](https://luajit.org/) (Lua 5.1 compatible, like the game client; on Windows `winget install DEVCOM.LuaJIT`). From the repository root:

```bash
luajit tests/run_tests.lua            # all specs
luajit tests/run_tests.lua detection  # only tests whose name contains "detection"
```

- `tests/wowmock.lua` mocks the WoW: Forever client API. It follows what is known about Forever: `UnitName` returns first name and surname, there is no `CombatLogGetCurrentEventInfo`, and `issecretvalue` exists.
- `tests/harness.lua` boots the addon in a fresh mock environment the way the client does (TOC order, SavedVariables, `ADDON_LOADED`, `PLAYER_LOGIN`) and fails a test if the addon swallowed any error.
- Each `tests/*_spec.lua` returns a list of `{ "name", function() ... end }`.

The mock can't prove rendering, real secure-template behaviour or real event payloads.

## Releases

1. Raise `## Version:` in `EnemyTracker.toc` and `ET.version` in `Core.lua`, and add a `## <version>` section to `CHANGELOG.md` (a test checks they agree).
2. Commit, then tag and push: `git tag v0.4.0 && git push origin v0.4.0`.
3. `.github/workflows/release.yml` runs the tests, builds `EnemyTracker-<version>.zip` with `tools/package.sh` (only the files the game loads, in one `EnemyTracker/` folder), and publishes a GitHub release with that version's changelog.
4. If the repository has the secret `CF_API_KEY` (a CurseForge API token) and the variable `CF_PROJECT_ID`, the same zip is uploaded to CurseForge for the game version matching `## Interface:` (16001 → 1.60.1, Forever). The CurseForge app then offers the update to everyone who installed the addon.
5. To check the CurseForge setup without releasing anything, run the workflow by hand (Actions > release > Run workflow, or `gh workflow run release`). It checks the token, the project ID and that CurseForge knows the game version, and its log names the flavor (Forever).

The CurseForge page text and avatar are in `docs/curseforge/` (`tools/textures/make.ps1` redraws the avatar with the textures).

## In-game acceptance checklist (§14)

1. `/reload` with an empty blacklist, then with a big one: no Lua errors (turn on `/console scriptErrors 1`).
2. `/et add Name`, `/et add` on a target, and right-click a target portrait and a name in chat. All three should add the player.
3. Restart the game: the list, stats, settings and positions are all still there.
4. A blacklisted player comes into nameplate range: one toast and one sound, and the counter goes up by 1. Nothing repeats while they stay visible.
5. They leave for more than 10 seconds and come back: a new alert.
6. Click the toast out of combat and they become your target. Do the same during combat: the hint text changes, and the click works after combat.
7. ✕ closes the toast; right-click also closes it. `/et unlock`, drag, `/et lock`, `/reload`: the position is kept. The size slider resizes the toast without a reload.
8. Several blacklisted players at once: separate toasts, then queued ones when all four slots are full. The counter shows the unique count.
9. Kill a blacklisted player: "I killed" +1. Get killed by one: "Killed me" +1. Run `/et debug` to see the lethal-hit log lines.
10. Dashboard: search, sort, clear stats (list entry and "last seen" kept), remove (with confirmation).
11. With `/et debug` on, check that nothing is logged every frame while idle.
12. Groups, with a friend: you `/et group create`, they join with the ID. Within ~10 seconds each sees the other's players in the dashboard (blue). `/et debug` logs "group ready" and the channel number. The channel does not appear in chat, and `/1` and `/2` are still General and Trade after a relog.
13. Add a player and change a description while both are online: the friend sees it within a few seconds. Log out, add someone, log back in: it reaches them after the reconnect.
14. A shared opposing-faction player comes into range: alert, note and flag as for your own.
