# Attune: Tier 0.5

Adds the Tier 0 to Tier 0.5 (Dungeon Set 2) quest chains to [Attune](https://warcraftratings.com) on WoW Forever.

It is a separate addon. It needs Attune installed and edits none of Attune's files.

## What you get

A **TIER 0.5** heading in Attune's list, between the class headings and Character Progression, with nine entries for your class:

- **Tier 0.5** (caption "Set"): an overview. All eight pieces as links, one row per hand-in quest, each row opening once the row above is done. Blue is done, red is not. Click a piece to open its chain.
- One chain per piece: **Bracers, Belt, Gloves, Boots, Legs, Shoulders, Helm, Chest**.

Each piece's chain shows the quests that lead to it, the items to gather with counts, the bosses to kill and the Tier 0 pieces to hand in. Anything you can own before its quest (a Tier 0 piece, a tradeable material, a vendor item, Argent Dawn reputation) has no line coming into it from above: it only feeds the turn-in below it. Pieces rewarded by the same quest (belt and gloves; boots, legs and shoulders; helm and chest) share that quest's chain, so their trees match apart from the piece they are named for. The description above each chain says where your Tier 0 piece drops and how it binds.

Finished pieces stay under the heading, ticked, until the whole set is done. Then they all move to Attune's Completed list together.

Hovering an item step in these chains:

- puts the tooltip and its Equipped comparison outside Attune's window, so the chain stays in view (when the screen has room beside the window), and
- ends the tooltip with a **How to get it** block: boss or trash source, how it binds, and the price from Auctionator's last scan for anything tradeable.

Every class is covered. Other classes' chains show when Attune's "See class quests for all classes" option is on.

## How it works

Attune keeps its chains in `Attune_Data` and indexes them at login. `Core.lua` runs at load, after Attune, and appends to those tables the way Attune's own `AttuneClassQuests.lua` does. Strings go into Attune's locale table only where Attune has none.

- `Data.lua`: quest IDs, quest text, Tier 0 pieces with their sources, item icons.
- `Core.lua`: builds the chains and registers them.
- `Tooltip.lua`: tooltip placement and the "How to get it" block.

Three things go past adding data. Each acts on this addon's chains only, and each falls back to Attune's normal behaviour if Attune changes underneath it:

| What | How |
|---|---|
| Finished pieces stay listed | `Attune_LoadTree` and `Attune_IsSkipped` are wrapped. Attune's "archive completed" setting is switched off for these chains for the length of one check, then put back. |
| Links turn blue after a hand-in | Attune marks link steps only in its login scan. After a hand-in, and once after login, the link steps whose target chain is complete are marked in Attune's saved progress. |
| Tooltips | A post-hook on `Attune_CreateNode` notes which chain cell shows which item. A post-hook on the game's `TooltipComparisonManager:AnchorShoppingTooltips` re-places the comparison. |

Attune IDs 8001 to 8179 are used: a block of ten per class and faction, 1 to 8 for the pieces and 9 for the overview. Progress is saved by Attune under those IDs, so the class order in `Data.lua` and the piece order in `Core.lua` must not change. Only your own faction's chains are registered.

## Data

Quest IDs come from QuestieDB's Forever database and wowhead.com/forever. Forever runs the class hand-in quests on IDs 84147 to 84210, plus 97411 to 97414 (Horde paladin) and 97447 to 97450 (Alliance shaman). Three Kings of Flame asks for the Ash of Asharell from Executor Asharell in the Burning Steppes, so the Silithus summon is gone.

Tier 0 sources come from the Wowhead guide's per-class tables, checked against QuestieDB's drop lists. Bind types come from the items' Wowhead tooltips.

Not included: quest reward lists. Attune's reward panel shows what the game client reports for a quest.

## Checking the data

```
python -m pip install lupa --target <folder>
python -I tools/check.py <folder> HUNTER Alliance
python -I tools/sim_list.py <folder>
python -I tools/sim_tooltip.py <folder>
```

`check.py` loads Attune's real data files and this addon in Lua 5.1, checks every step against `tools/wowhead.json`, runs Attune's own index function over the result and prints one class's chains. It also replays Attune's back-fill (a finished step ticks every step above it) with everything a character can own early, and fails if that ticks a quest. `sim_list.py` runs the keep-listed override and the link marking against a cut-down copy of Attune's list builder. `sim_tooltip.py` runs the tooltip code against stand-in frames. `fetch_wowhead.py` refreshes `wowhead.json`. `questiedb.py` reads QuestieDB's database.
