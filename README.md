# QuestTidy

Quest log tools and a lighter bag for **World of Warcraft: Forever**.

QuestTidy extends Blizzard's native interface with tracking shortcuts, exact Wowhead quest links, and a review of quest-related bag items. It targets Forever **1.60.1**, interface **16001**.

## What it does

- **Track all quests** restores tracking across the full quest log, including collapsed zones.
- **Track ready quests only** leaves only quests the client marks ready to turn in tracked. Talk-only quests count when the client marks them ready.
- **Untrack all** removes watches across all zones without abandoning quests.
- **Target and mark** a nearby quest NPC from an unfinished objective in the on-screen tracker.
- **Wowhead comments & tips** adds an action to each native quest menu. The selected URL identifies the exact quest ID, including chain steps with identical names.
- **Review quest items** adds an option to native bag menus. It shows carried quest-related items and offers individual deletion confirmation where quest use is unknown.

QuestTidy does not replace the quest log or bags. It does not change Blizzard's automatic tracking preference. Objective progress may track a quest again.

## Install or update

1. Download `QuestTidy-<version>.zip` from the Assets section of the [latest GitHub release](https://github.com/abalbin/QuestTidy/releases/latest).
2. Quit WoW and extract the ZIP into `_forever_/Interface/AddOns`.
3. Check that the path ends in `Interface/AddOns/QuestTidy/QuestTidy.toc`.
4. If upgrading from the prototype, move `ForeverQuestNotes` out of `Interface/AddOns` so both addons do not load together.
5. Start WoW and enable **QuestTidy** in the AddOns list.

A repository checkout contains the contents of the addon folder. Name its installed folder `QuestTidy` if you install from a checkout.

## Target and mark a quest NPC

Outside combat, hover over a tracked objective such as **9/10 Slavering Ghoul slain**. A marker appears on its left. Hover over the marker to check the NPC name. Left-click to target a nearby NPC with that exact name. If the NPC is already selected, left-click to apply the marker. Right-click to cycle through the eight raid markers. QuestTidy remembers your choice across sessions.

QuestTidy reads English kill and conversation objectives directly. For items and special objectives it also checks an offline Classic database against the quest ID and objective text. For example, Felstone Field Cauldron Key leads to Cauldron Lord Bilemaw. If an item has several sources, **Shift-right-click** the marker to cycle through them before targeting. The tooltip shows the selected NPC. Classic data can differ from Forever, and common world drops are filtered out.

For any missing or incorrect target, hover the unfinished line in the tracker while submitting `/qtag Exact NPC Name` in chat. The override is saved for that quest and objective across characters. Use `/qtag clear` over the same line to restore automatic targeting.

Completed objectives have no marker button. Raid marking requires leader or assistant permissions. If you have standalone QuestTag enabled, it handles the marker button.

## Track quests

Open **Map & Quest Log**, then use **Track quests** above the search field. Choose **Track all quests** or **Track ready quests only**. The separate **Untrack all** button clears existing watches.

Ready-only mode removes nonready watches and adds missing ready quests. Existing ready watches stay tracked. The client may limit tracking or refuse individual changes. QuestTidy reports those failures instead of claiming every quest was tracked. Changes are unavailable during combat. Ready-only mode also honors the client's untracking restrictions.

## Look up current quest comments

Right-click a quest title and choose **Wowhead comments & tips**. Copy the selected URL with **Ctrl+C** or **Command+C**, then paste it into your browser.

WoW addons cannot make arbitrary web requests. QuestTidy does not download comments, open a browser, or copy automatically to the clipboard. The browser URL is the route to current reports. Bundled advice is a dated snapshot and initially covers **The Karnitol Shipwreck**, quest **1456**, reviewed **November 17, 2026**. The low-drop warning describes anecdotes, not a confirmed bug or a measured drop rate. Other quests still receive their exact comments link.

## Review quest items

Open a bag's portrait or settings menu and choose **Review quest items**, or run `/questtidy bags`. The review scans carried bags, including a reagent bag where present. It excludes bank storage and the keyring.

The list puts items the client flags or classifies as quest items first. Other items linked to quests appear in a separate section. Hover an item icon to see its tooltip.

Use **All items**, **Current zone**, or **Other zones** to filter the review by the associated quest's in-game destination. Items whose destination is unavailable appear under **All items**. Changing views leaves each stack's deletion protections in place.

Choose **Find in bags** to open the native bag and briefly outline the exact stack. The review closes so you can see the bag. Reopen the review to return to the same filter.

QuestTidy checks both bag metadata and item objectives in the quest log. A match can show the active quest's name and protects the item through turn-in. Quest starters are also protected, including starters whose quest was completed before, because they may be repeatable or useful later. Scorpashi Venom and Aged Kodo Hide also have a verified ID match for [Reagents for Reclaimers Inc.](https://www.wowhead.com/forever/quest=1459/reagents-for-reclaimers-inc).

The **Use unknown** label means an item may still be needed for an active, future, repeatable, or shared quest. The client exposes limited quest associations, and ordinary items used by quests may be absent from the review. If you see **Quest check incomplete**, expand your quest log and refresh the bag review before attempting deletion.

To discard an item you have reviewed, choose **Delete...** and read the confirmation. Deletion applies to the **entire displayed stack** and is irreversible. There is no bulk deletion. QuestTidy rechecks the item instance, location, stack count, lock, quest status, cursor, and combat before requesting deletion. A moved or changed item requires a fresh review. Missing data disables deletion.

The native deletion API may restrict addon calls. A request is not proof that the item was deleted. Confirm the result in the refreshed bag. If the client refuses, use WoW's ordinary bag controls. No item is deleted merely by opening the review or installing the addon.

## Chat commands

- `/questtidy track` tracks all eligible logged quests.
- `/questtidy ready` leaves only ready-to-turn-in quests tracked.
- `/questtidy untrack` removes current watches.
- `/questtidy bags` opens quest-item review.
- `/questtidy 1456` opens that quest's notes and comments URL.
- `/questtidy help` shows usage.

`/qt` is the short alias. `/fqn` remains an alias for prototype users.

## Test and contribute

Run `luajit tests/run.lua` from the addon directory. The checks execute the actual addon Lua against documented client API test doubles. They do not prove in-game layout, protected-action behavior, or another addon's compatibility. [TESTING.md](TESTING.md) lists the client checks, and [CONTRIBUTING.md](CONTRIBUTING.md) describes how to contribute.

The code targets Blizzard's mirrored Forever UI source at commit `3d8abb1da73acd38e412e24fb3f99454a6392346`, build `1.60.1.70959`. [Report an in-game bug](https://github.com/abalbin/QuestTidy/issues/new?template=bug_report.yml).

## Sources

- [Forever quest menus and tracking](https://github.com/Gethe/wow-ui-source/blob/3d8abb1da73acd38e412e24fb3f99454a6392346/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/QuestMapFrame.lua).
- [Quest API and ReadyForTurnIn](https://github.com/Gethe/wow-ui-source/blob/3d8abb1da73acd38e412e24fb3f99454a6392346/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestLogDocumentation.lua).
- [Native bag menus](https://github.com/Gethe/wow-ui-source/blob/3d8abb1da73acd38e412e24fb3f99454a6392346/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua).
- [Bag item quest metadata](https://github.com/Gethe/wow-ui-source/blob/3d8abb1da73acd38e412e24fb3f99454a6392346/Interface/AddOns/Blizzard_APIDocumentationGenerated/ContainerDocumentation.lua).
- [Item identity and deletion APIs](https://github.com/Gethe/wow-ui-source/blob/3d8abb1da73acd38e412e24fb3f99454a6392346/Interface/AddOns/Blizzard_APIDocumentationGenerated/ItemDocumentation.lua).
- [Wowhead tooltips documentation](https://www.wowhead.com/tooltips).
- [Quest 1456 and player comments](https://www.wowhead.com/forever/quest=1456/the-karnitol-shipwreck#comments).

## License

QuestTidy code is [MIT](LICENSE). The separate [quest data](QuestTargets.lua) derives from [CMaNGOS Classic DB](https://github.com/cmangos/classic-db) and includes its GPLv3 license and notices. World of Warcraft and Wowhead are owned by their respective owners. QuestTidy is an independent community addon.
