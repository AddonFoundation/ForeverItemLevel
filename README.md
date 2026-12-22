# Forever Item Level 0.1.8

A dependency-free alpha addon for World of Warcraft Forever, interface 16001. Extract the release ZIP into `World of Warcraft/_forever_/Interface/AddOns/`. The resulting path should end in `ForeverItemLevel/ForeverItemLevel.toc`. Enable Forever Item Level on the character selection screen, log in, and run `/fil status`.

The TOC also declares interface 16002 for the 1.60.2 PTR. Runtime compatibility on that client still needs testing. [Client build list](https://warcraft.wiki.gg/wiki/Public_client_builds)

## Settings

Use `/fil` for help. Each toggle takes effect on the next panel refresh or tooltip build. The account-wide settings table is `ForeverItemLevelDB`. Upgrading preserves existing size, position, bank and mouseover preferences.

| Command | Effect | Default |
|---|---|---|
| `/fil character` | Toggle equipped overlays and the character average | On |
| `/fil inspect` | Toggle the inspection panel display | On |
| `/fil mouseover` | Toggle player tooltip averages and background inspection | On |
| `/fil tooltips` | Toggle effective item levels and equipped comparisons | On |
| `/fil bags`, `/fil bank` | Toggle overlays independently on Blizzard inventory and bank buttons | Both on |
| `/fil quality` | Toggle quality colors on icon overlays | On |
| `/fil style icon` | Large outlined numbers at the bottom of equipped icons, smaller numbers at the upper left in bags and bank | On |
| `/fil style outside` | Gold numbers beside paper doll slots and above weapons | |
| `/fil style custom` | Use the saved position for every overlay | |
| `/fil size 14` | Set base font size, 8 through 24. Icon-style equipped labels add four points | 12 |
| `/fil position TOPLEFT` | Activate custom style with TOPLEFT, TOPRIGHT, BOTTOMLEFT, BOTTOMRIGHT or CENTER | BOTTOMRIGHT in custom style |
| `/fil debug` | Toggle inspection-response logging | Off |
| `/fil status` | Print client and addon versions, API capabilities, panel adapters, settings switched off and session errors | |
| `/fil reset` | Restore all FIL defaults | |

## Reading levels and comparisons

FIL asks for the effective level of the full item link. Quality and equip location come from item metadata. Item tooltips compare rings and trinkets with each occupied matching slot. Generic one-hand weapons compare with the main hand and an equipped off-hand weapon. Two-hand and main-hand-only weapons compare with the main hand. Shields, held items and off-hand-only weapons compare with the off hand. Ranged weapons, thrown weapons and relics compare with the ranged slot. A green or red signed difference describes item levels only. Stats, equip eligibility, set bonuses and the cost of giving up an off hand require separate evaluation.

The player average uses the positive, finite equipped value returned second by `GetAverageItemLevel()` when available and equipped links have resolved. Otherwise FIL uses its slot calculation. The inspection panel uses the slot calculation, so their averages may differ from Blizzard's player figure.

* The fallback uses slots 1–18 except shirt (4). Tabard (19) and ammunition are outside the average. Shirts and tabards can still have icon overlays.
* Empty slots count as zero. A two-handed main weapon with an empty off hand removes that off-hand slot from the denominator. Two occupied hands count separately. Ranged weapons and relics share one slot, counted even when empty.
* An occupied slot with an unresolved link, metadata or effective level leaves the average pending. Resolved equipment can already have overlays. A wholly empty local character has a fallback average of zero.
* Inspection waits for a matching ready GUID. A ready snapshot with no link, ID or texture in a slot reports that slot as empty. The API cannot distinguish a genuinely empty slot from a server omission with all three values absent. A wholly empty remote snapshot stays pending and is never cached.
* Mouseover averages expire after 120 seconds. FIL checks combat, inspect eligibility and manual or outstanding requests. The server enforces inspection range. Requests are at least four seconds apart. FIL never calls `ClearInspectPlayer`. An unanswered external request releases FIL's wait after 12 seconds. The mouseover cache prefers a valid native equipped average after a GUID-matched inspection response, with the slot calculation as fallback. For a missing average, enable `/fil debug` and hover a nearby player. `/fil status` reports the last mouseover decision.

## Compatibility evidence

**Reported in the running client by the project owner.** Build 71542 returned version 1.60.1, interface 16001. The Tuskblade Halberd link returned effective level 60, preview flag false and sparse level 60. The helmet returned 55 at position four of `C_Item.GetItemInfo(id)`. The original unconditional item script hook raised the supplied usage error.

**Reviewed in the public Forever UI source.** The generated item API describes the detailed return tuple. The Camelot paper doll reads equipped average from the second result. Runtime status reports the path FIL selects. [Item API](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/ItemDocumentation.lua) · [Paper doll](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_UIPanels_Game/Camelot/PaperDollFrame.lua)

The tooltip processor registers post-calls by data type. FIL uses those when present and checks each individual frame's script support before installing a legacy hook. The code reads primary item links or item GUIDs and resolves unit identity before accessing the cache. [Tooltip processor](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua) · [Displayed items and units](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_SharedXMLGame/Tooltip/TooltipUtil.lua)

The inspect UI loads on demand and matches the ready GUID to its unit. Bags expose indexed button iteration with per-button bag IDs. Bank pages use an active pool and separate bank tab and container slot getters. FIL observes Blizzard frames only. Replacement inventory UIs such as Baganator may hide those frames. [Inspect readiness](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_InspectUI/Mainline/InspectPaperDollFrame.lua) · [Inspect slot XML](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_InspectUI/Camelot/InspectPaperDollFrame.xml) · [Bag frames](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua) · [Camelot bank](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_UIPanels_Game/Camelot/BankFrame.lua) · [Bank buttons](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.lua)

**Still requires in-game validation.** The public branch is a moving reference. Native average values, socketed or scaled links, tooltip localization and layout, inspection timing, range checks, combat restrictions, combined bags and bank page recycling need a build 71542 run. See [the manual test checklist](TESTING.md).
