# Changelog

## v1.6.1

- The "Writs on map" switch is now a normal checkbox called "Show all writs on map", in the filter bar of the Writs tab. The price filter button is narrower.
- Writs, Crates and Shopping have one filter bar at the top, same size and place in every tab, so nothing jumps around when you switch tabs. In the Shopping tab it holds the route options, and the summary and the Buy list, Show in AH and Clear list buttons moved to the bottom. "Hide filters" also works there.
- "Show route" button in the Shopping tab: turns the route on and opens the world map.
- The zone filter in the Writs tab can pick several zones, or all of Eastern Kingdoms or Kalimdor with one click. Its popup groups the zones by continent and shows how many writs each has; the button is smaller. The Shopping List Generator uses the same popup.
- Smarter shopping route: it is ordered by travel time instead of distance. It flies between the flight paths your character has learned (WritFinder learns them when you open a flight master's map) and takes boats, zeppelins and the Deeprun Tram where that is faster. On the map, the route runs through the flight masters and docks it uses, each with its own icon (hover it to see what to do there); flights are blue and ships dashed; in the Shopping tab an icon before the zone shows where you fly or sail, the row's tooltip says how, about how long and what the flight costs, the bottom line shows the time for the whole route (an estimate: it uses straight lines and does not know about mountains), and the flight costs stand under "Flight paths". Both can be turned off at the top of the Shopping tab.
- Route arrow: a small arrow on screen points to the next place on the route and says what to do there (walk to a flight master and fly on, take a boat, turn in), with the distance. Drag it to move it, right-click or `/writs arrow` to hide it. On the world map a line now also leads from you to the first stop.
- Shopping List Generator (Rep tab): choose the next tier, the one after or your own amount of rep, which tiers, which zones to turn in at (or a whole continent) and a maximum price per writ. WritFinder picks the cheapest writs per rep, shows the total, and puts them on your shopping list with one click.
- Rep tab redesign: the reputation summary and the generator sit on cards; the "Turn-ins needed" table is collapsed by default and shows the cheapest mix for the next tier in its bar. Click it to open the table.
- Price filter in the Writs tab: a maximum price per writ (writ plus item) and/or only some price ratings. It applies to the list and to the writs on the map, and has its own button in OpenMap's map menu.
- Fixed: the first "Buy list" after a reload or login showed everything as sold out and its buy button did nothing.
- Buy list searches the AH more reliably: it waits until the game knows the item, searches again when the AH answers with an empty result, and finds weapons and armor.
- Fixed a Lua error when closing the world map.
- Crates tab: when part of a bundle is already in your bags, the bundle price now says how many you still buy (e.g. "8x 5g 20s"), and the tooltip shows the price of the whole bundle.
- The zone and price popups have a border.
- Sold-out detection checks again directly with the auction house before it trusts an empty search, so an old price no longer stays up for an item that is gone. A combo whose item just sold out stays in the Writs list, greyed out with a red "sold out".
- The writ icon (Writs and Shopping tab) is grey and does not search while the requested item is neither in your bags nor on the AH, so you don't buy a writ without its item. When a search finds an item sold out, the chat says so.
- Fixed: an item that is not listed at all kept its old price, because the auction house's empty answer was taken for "no answer yet".
- `/writs debug` shows in chat what an AH search found, for bug reports.
- AH results for variants of an item with a suffix ("... of the Owl") no longer count as the item's price.
- Things you own but that are not in your bags now say where they are: blue "in bank" or "in mail" instead of a green "you have it" (writs, items, crates and bundles; bundles also show how many of yours are in the bank).
- Turning in all sealed crates no longer leaves the last one behind when the quartermaster offers its quest a moment late.

## v1.6.0

First public release.

- Writs tab: Craftsman's Writs sorted by gold per reputation (writ plus requested item), daily turn-in tracking with reset countdown, hard turn-in marks.
- Use my crafting: learns your recipes from the profession window and uses crafting cost when it is cheaper than the AH.
- Crates tab: Waylaid Crates sorted by gold per Merchant's Favor, cheapest bundle per crate, Forged Delivery Receipt mode.
- Turn in all sealed crates at once at the crate quartermaster, with a chat summary.
- Turn-in locations on the world map and minimap, with price rating on the map badges. Locations for 142 of 149 writs are built in (from QuestieDB), so Questie is no longer required.
- HereBeDragons is now bundled, so map icons work without GatherMate2 or RXPGuides.
- Shopping list with a route on the world map. Drag over the bag icons in the Writs tab to add or remove several writs at once. If an AH search no longer finds a writ's item (or the writ), a popup tells you and the writ is removed from the list and route.
- Buy list: checks the shopping list on the AH, shows writs and items side by side with the total, then buys them one click at a time (item before writ, sold-out combos skipped, price check before commodity purchases). Bought items count as owned while they are still in the mailbox.
- Rep calculator for the next two reputation tiers, including the cheapest mix of writs and receipts.
- Prices from a full AH scan, from every AH search, or from Auctionator.
- Minimap button (LibDataBroker / LibDBIcon).
- Customization in the settings: map and minimap icon size, window size, route line width and opacity.
