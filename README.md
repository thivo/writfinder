# WritFinder

Addon for WoW Forever (Interface 16001). Finds the cheapest Craftsman's Writs per reputation and the cheapest Waylaid Crates per Merchant's Favor, and shows where to turn them in.

## Features

- **Writs:** all Craftsman's Writs sorted by gold per rep (writ + requested item). Stuff you already have counts as free. Each writ can be turned in once per character: writs you already did are hidden (or shown with a check), and the top of the window shows how many you have done.
- **Use my crafting:** open your profession window once and WritFinder compares the AH price of the requested item with what it costs you to craft it.
- **Crates:** Waylaid Crates sorted by gold per Merchant's Favor (crate + cheapest bundle). Also has a mode for Forged Delivery Receipts.
- **Turn in all crates at once:** talk to the crate quartermaster with two or more sealed crates and WritFinder turns them all in and posts a summary in chat.
- **Map:** turn-in locations on the world map and minimap, built in for 142 of 149 writs. Hover a badge for price and rating, click it to put the writ on your shopping list.
- **Price filter:** show only writs up to a price (e.g. 5g for writ plus item) or only some price ratings, in the list and on the map. With OpenMap it has its own button on the map.
- **Shopping list:** click the bag icon in a row, or hold the mouse button and drag over several bag icons. The Shopping tab and the map show the list as a route starting near you. If "Show in AH" finds that an item or writ is sold out, a popup tells you and the writ is taken off the list, so you don't buy the other half.
- **Smart route:** the shopping route is ordered by travel time. It flies between the flight paths your character has learned (WritFinder learns them when you open a flight master's map) and takes boats, zeppelins and the Deeprun Tram where that is faster. The map shows walking, flights and ships in different lines, and the list shows how you get to each stop. A small arrow on screen points to the next place and says what to do there (fly, take a boat, turn in).
- **Buy list:** checks the whole shopping list on the AH and shows writs and items side by side with the total. Combos with a sold-out half are skipped. Then one click per purchase (Blizzard doesn't allow more), item before writ. A key can be bound to "Buy next".
- **Rep calculator:** how many writs or receipts you need for the next tiers and what that costs. Counts the one-time quests Shipping Label, You're Hired! and Special Deliveries you haven't done yet.
- **Shopping List Generator:** pick a goal (next tier or any amount of rep), tiers, turn-in zones and a max price, and WritFinder fills your shopping list with the cheapest open writs that get you there.
- **Party list:** share your shopping list with your group. Changes sync for everyone who accepted; your own list stays separate.
- **Customization:** sliders in the settings for map and minimap icon size, window size, and route line width and opacity.
- **Prices:** from a full AH scan (once per 15 min), from every normal AH search, or from Auctionator.

## Installation

Install it with the CurseForge app, or download the zip from [Releases](../../releases) and extract it to `World of Warcraft\_forever_\Interface\AddOns\`.

## Commands

| Command | |
|---|---|
| `/writs` | open/close the window (`/writfinder` works too) |
| `/writs scan` | full AH scan, auction house must be open |
| `/writs buy` | buy the shopping list, auction house must be open |
| `/writs map` | map icons on/off |
| `/writs minimap` | show/hide the minimap button |
| `/writs reset` | clear saved prices |
| `/writs arrow` | show/hide the route arrow |
| `/writs debug` | show in chat what AH searches find (for bug reports) |
| `/writs help` | list commands in chat |

Settings and an in-game help page are behind the gear button in the window.

## Optional addons

WritFinder works without any other addon. If installed, it uses Auctionator (prices, AH search), Questie/QuestieDB (live turn-in locations), OpenMap (map button) and TomTom (waypoints).

## License

Copyright (C) 2026 thivo. Licensed under the [GNU GPL v3](LICENSE) or later.

The built-in turn-in locations come from [QuestieDB](https://github.com/Questie/QuestieDB) (GPLv3) – thanks to the Questie team.

The flight path, boat and zeppelin data in `TravelData.lua` comes from [OpenMap](https://github.com/openmap-world/openmap) (MIT, see `LICENSE-OpenMap.txt`).

Libraries in `Libs/` belong to their authors: LibStub, CallbackHandler-1.0 and LibDBIcon-1.0 (Ace3 BSD license), HereBeDragons-2.0 by Nevcairiel (BSD), LibDataBroker-1.1 by tekkub (see `Libs/LICENSE-LibDataBroker.txt`).
