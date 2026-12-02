# Changelog

## 0.7.0

- **New name: Foe Ledger** (was Know Your Enemy). Your lists, settings, groups and the `/et` command stay as they were.
- **Shared groups pass on what players look like:** race, class, level and guild go to the other members, so a player added by a friend shows the race portrait, class icon, level and guild without you having seen them. Players already shared before this version catch up too, within a few minutes of both of you being online. Members on older versions keep syncing; they just do not get the portraits.
- **Class medallions:** painted round class icons for hunters, shamans, druids, paladins and rogues in the journal; the other classes keep the game's class circles for now.

## 0.6.0

- **New name: Know Your Enemy** (was Enemy Tracker), with a new icon: the skull wax seal. Your lists, settings and the `/et` command stay as they were.
- **Journal look, redrawn:** every window now follows the bounty hunter's journal: a leather cover with a wax seal and a forged close button, parchment pages, red-wax and leather buttons in bronze frames.
- **Dashboard:** search and a faction select over the list; each player has a race portrait with the faction emblem and class icon on its corners, when they were last seen ("3 h ago", "2 d ago", "long ago" with a date) and kills, and a warning sign while they are near. The page of the selected player shows the portrait, faction, level, class and guild, kills each way and a larger box for the description.
- **Race portraits:** the race of listed players is remembered when seen.
- **Players of your own faction** show their description in the list instead of a dash.
- **Alerts** are parchment notices sealed in red wax.
- The options scroll, so nothing falls off the bottom of the window.

## 0.5.0

- **Ledger look:** windows are now a leather-bound book with parchment pages, a wax seal and a gold ornament, on our own textures. The old flat look is still there: tick **Old interface** in the options (it takes a reload).
- **Kill statistics are back** without the combat log: your (or your pet's) killing blows on listed players, and deaths whose killing blow in the death recap is a listed player you saw.
- **Repeat killers:** a player not on your list who kills you twice within 30 minutes brings up a question whether to add them.
- **Nameplate flag** over listed players, to spot them in a crowd (can be turned off in the options).
- **Level, class and guild** of listed players are remembered when seen; names in the list are shown in class colour with the level.
- **Swear filter:** swear words in descriptions are masked, including descriptions shared by groups.

## 0.4.0

- **Alert about:** choose who raises alerts: enemies only (default), everyone, or nobody. Players of your own faction on your list are still tracked and flagged, but stay quiet with "enemies only".
- **New look:** flat, minimal style for the dashboard, groups window, alerts, description notes and the nearby counter.
- **Nearby list:** click a name in the counter's list to target that player (outside combat).
- **Groups:**
  - Joining and messaging work on Forever.
  - New members receive the whole shared list, and lists that missed each other catch up within minutes, without a reload.
  - Only the member who added a player can remove them from the group; anyone else removes them only from their own list.
  - The groups window shows how many players are on the shared list and how many members are online.
  - `/et group debug` prints what is needed to find connection problems.
- **Language:** choose English or Russian in the options or with `/et lang`.

All members of a group need this version: older versions do not understand the new shared record format.

## 0.3.0

- Shared groups: friends pool their lists over a hidden chat channel, without any server.
- The dashboard lists players shared by your groups and can copy one into your own list.

## 0.2.0

- One description per player, shown in a corner note when they are detected.
- Red flag next to listed players in chat and unit tooltips.
- Alerts only for the opposing faction.
- Group members, their targets and the focus target as detection sources.
- Typed names are confirmed against players seen this session.
- Saved data moved to a versioned format (upgraded automatically from 0.1.1).

## 0.1.1

- First version: personal blacklist, nearby detection, alerts with sound, nearby counter, kill statistics, minimap button.
