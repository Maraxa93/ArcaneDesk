# Changelog

## 0.10.25-alpha
- Rebranded the addon as ArcaneDesk, including the addon manifest, namespace, SavedVariables and /ad slash command.
- Added the new ArcaneDesk icon and updated the in-game header texture.
- Replaced the destructive History clear action with non-destructive period filters: Today, Last 7 Days, This Month and All Time.
- Fixed History period filtering to use the timestamp when gold was recorded.
- Fixed History empty-state layout so it no longer overlaps the period filter buttons.

## 0.10.22-alpha
- Fixed Discovery provider summaries dropping Enchanting when earlier Mage utility and profession offers filled the former 84-character offer field.
- Prioritized Enchanting above secondary profession offers and expanded the offer budget dynamically while keeping the full addon-message packet within 250 bytes.
- Added a regression test based on a crowded Food, Water, Portal, Enchanting and Tailoring offer list.

## 0.10.21-alpha
- Added a Clear History action in the Orders History view with an explicit confirmation dialog.
- Clearing history removes completed, declined, and cancelled entries only; pending and accepted orders remain intact.
- The confirmation warns that Total Received will be reset along with deleted history.
- Added regression tests for selective deletion, pending/active order retention, and gold total reset.

## 0.10.20-alpha
- Removed the Edit Gold action from Order History.
- Made each recorded gold receipt immutable in the database; repeated attempts to change an amount are rejected.
- Kept a one-time Record Gold action for older completed orders that do not yet have a recorded receipt.
- Added regression tests confirming receipts cannot be edited and legacy missing receipts can be recorded only once.

## 0.10.19-alpha
- Added manual Gold Received entry when a provider completes an accepted order, including gold/silver amounts such as 12.50.
- Added per-order receipt values and a Total Received figure in Order History, counting only completed provider-side and local orders.
- Added an Edit Gold action for completed history entries so receipts can be corrected or entered later.
- Added tests for totals, customer-side exclusion, invalid amounts and failed completion synchronization.

## 0.10.18-alpha
- Added buyer-side toast notifications for accepted, declined, completed and cancelled online orders.
- Added a clear message when a provider is unavailable or cannot store an incoming request.
- Reused the existing notification queue so incoming orders and status updates do not overlap; duplicate status packets do not create repeat notifications.
- Added automated tests for buyer notifications across valid status transitions and provider-unavailable ACKs.

## 0.10.17-alpha
- Added an on-screen notification for newly received online orders, with customer, service, request and price details.
- Added Accept and Decline actions, a dismiss control and automatic timeout after 12 seconds.
- Queued multiple incoming order notifications and prevented duplicate deliveries from displaying duplicate pop-ups.
- Added a communication regression test for exactly-once notification triggering.

## 0.10.16-alpha
- Recover outgoing online orders left in the transient Sending state after a client reload by marking delivery as unconfirmed.
- Ignore online-order acknowledgements with unsupported status values.
- Added regression tests for reload recovery and acknowledgement validation.

## 0.10.15-alpha
- Grouped enabled Food, Water and Portal catalogue entries in Provider Discovery without duplicating their parent services.
- Kept a single active item or destination identifiable, while summarizing multiple entries by category count.
- Combined Enchanting recipe offers with the Enchanting profession service and improved summary space for other professions.
- Added Lua 5.1 unit tests for discovery summaries, online order acknowledgements, duplicate messages, status transitions and send failures.

## 0.10.14-alpha
- Continued pre-release development in the existing 0.10.x alpha version line.
- No functional changes; version metadata only.


## 0.10.13-alpha
- Made Overview metric cards wrap into responsive rows when the main window narrows.
- Resized Provider Profile and Quick Actions panels to stay inside the Overview workspace.
- Made the Orders form, filters, empty state and order rows adapt to the available width.


## 0.10.12-alpha
- Made profession slot filters wrap to additional rows when the catalogue becomes narrow.
- Made rarity filters, including No output, wrap inside the available width in both Professions and Enchanting.
- Recalculate filter positions after resizing the main window so no filter button remains outside its right edge.


## 0.10.11-alpha
- Moved rarity labels beneath item details on the left side of recipe cards to prevent overlap with Save and offer controls.
- Increased Enchanting recipe card height slightly to accommodate the rarity line cleanly.


## 0.10.10-alpha
- Moved the Enchanting Open action to the shared top-right profession button, matching Open Tailoring.
- Removed the duplicate lower Open Enchanting button and moved Rescan into the freed top-right position.


## 0.10.9-alpha
- Added a No output rarity filter so Enchanting recipes without craftable item outputs remain discoverable.
- Widened rarity filter buttons to prevent the Uncommon label from truncating.
- Limited item-quality refreshes to item IDs requested by the rarity scanner and debounced bursts of item data events.
- Kept unresolved item data separate from recipes that genuinely have no output item.


## 0.10.8-alpha
- Fixed Provider profile panels overflowing the main window after resizing smaller.
- Added a clipped, scrollable Provider workspace with vertical mouse-wheel scrolling.
- Stacked Provider editor and preview panels automatically when the window becomes narrow.


## 0.10.7-alpha
- Fixed profession catalogue selection being reset by background scans and stale delayed Open/scan callbacks.
- Added an in-catalogue Open [Profession] button for the selected non-Enchanting profession.


## 0.10.6-alpha
- Added item rarity labels, multi-select rarity filters and rarity-first sorting to profession catalogues, including Enchanting.
- Moved Enchanting out of ArcaneDesk and into Profession Services alongside other learned professions.
- Migrated existing Enchanting service visibility and price settings into the profession service profile.


## 0.10.5-alpha
- Fixed overlapping service rows, profession summary and discovery footer in the Provider profile preview.
- Reflowed enabled services and resized the profile panels based on visible rows and available workspace height.


## 0.10.4-alpha
- Increased the default workspace size and added a draggable resize handle.
- Saved the window dimensions per character and restored them after reload.
- Expanded profession and Enchanting recipe rows with the window width.


## 0.10.3-alpha
- Moved Enchanting into the Primary Professions selector alongside learned primary professions.
- Grouped Primary and Secondary professions on one screen, removing the separate top-level Enchanting tab.
- Added per-profession search-by-equipment-slot filtering using crafted item equipment locations.


## 0.10.2-alpha
- Moved Enchanting into the Professions workspace as an in-page tab.
- Added recipe search to the general profession catalogue and equipment-slot filters to Enchanting.
- Added the ArcaneDesk book-and-stars icon to the in-game addon list and workspace header.


## 0.10.1-alpha
- Added a diagnostic command to test addon-message communication through a shared temporary custom chat channel.
- Added automatic ping replies from other ArcaneDesk clients in the test channel.
- Added clear reporting for unsupported channel APIs, join failures, send errors and unconfirmed delivery.
- Kept custom-channel testing isolated from existing provider discovery, whisper communication and online orders.

## 0.10.0-alpha
- Added direct online service requests from the Provider Discovery cards and Orders composer.
- Added persistent incoming and outgoing remote order records alongside existing local orders.
- Added remote order receipt acknowledgements and synchronized Accept, Decline, Complete and Cancel transitions.
- Added role-aware order status validation and peer/order matching to prevent unrelated clients from changing an order.
- Added provider heartbeat polling over direct whispers, live status updates and offline detection for discovered providers.
- Kept order and heartbeat packets on WHISPER only, with payload length and field validation.
- Preserved the existing local order workflow and local order history.

## 0.9.0-alpha
- Added Provider Discovery over PARTY, RAID, GUILD, INSTANCE_CHAT and direct WHISPER addon-message routes.
- Added automatic provider replies with status, public display name, note, learned profession summary and active offer summary.
- Added a Discovery workspace with Scan Group, Scan Guild, direct Scan Player and Clear actions.
- Added session-only discovered-provider results with status and last-seen ordering.
- Kept discovery request/reply payloads below the 255-byte addon-message limit.
- Updated Provider profile copy to explain group/guild discovery publishing.

## 0.8.5-alpha
- Added secure Make buttons to Food, Water and Portal entries in Item Catalog.
- Matched each catalogue entry to the learned spell ID detected by the Spellbook scanner.
- Disabled Make for spells that are not learned; no spell is cast automatically.
- Used SecureActionButtonTemplate attributes so casting is performed by the player's click.
- Locked workspace navigation and open/close actions during combat while leaving prepared Make buttons usable.
- Deferred UI refreshes and secure spell-attribute changes until combat ends.

## 0.8.4-alpha
- Added in-game hover tooltips to profession catalogue and Enchanting recipe rows.
- Captured output item links, item IDs and recipe links from Forever's TradeSkillUI APIs during scans.
- Persisted Enchanting tooltip link data in the character recipe cache.
- Added lazy tooltip-link resolution for older cached recipes without refreshing their scan data.
- Hovering a crafted recipe shows its produced item; Enchanting uses the recipe/enchant link when no output item exists.

## 0.8.3-alpha
- Reset the window to screen center on upgrade from the previous off-screen position format.
- Replaced header mouse-down/up handling with WoW's native drag-start/drag-stop lifecycle.
- Kept the entire window clamped to the screen and added `/ad reset` as a recovery command.
- Saved the updated normalized position under a new SavedVariables key.

## 0.8.2-alpha
- Fixed the main addon window returning to the screen center after being reopened or recreated.
- Saved the main window's normalized screen position in character SavedVariables after dragging and when hiding.
- Restored the saved position on creation and safely adjusted it when screen resolution or UI scale changes.

## 0.8.1-alpha
- Changed profession discovery to use the character's learned profession indices from GetProfessions and GetProfessionInfo.
- Filtered Services and Profession Catalog to show only professions confirmed as learned by the current character.
- Kept GetAllProfessionTradeSkillLines as a strict positive-skill fallback for clients without the learned-profession APIs.
- Preserved learned primary and secondary profession detection, cached recipes and per-profession offers.

## 0.8.0-alpha
- Added automatic detection of learned primary and secondary professions through the Forever TradeSkillUI API.
- Added dynamic profession service cards with skill level, profession type, per-profession offer toggle and price.
- Added direct Open & Scan actions to refresh profession skill data and cache the profession's current recipe list.
- Added a Profession Catalog workspace with per-profession selection, Known/Missing/All loaded filters, recipe icons and individual offer prices.
- Cached profession recipe snapshots per character and profession using Forever's GetFilteredRecipeIDs and GetRecipeInfo APIs.
- Preserved per-profession and per-recipe offers and prices in SavedVariables.
- Included enabled profession services in the Overview count and local Provider preview.
- Kept the existing Enchanting recipe catalogue and Mage Food/Water/Portal services intact.

## 0.7.4-alpha
- Changed All Orders to show only new Pending requests.
- Accepted orders now disappear from All Orders immediately and appear in the Accepted view.
- Removed the redundant Pending tab; the Orders workspace now has All Orders, Accepted and History.
- Kept Completed, Declined and Cancelled orders in History.

## 0.7.3-alpha
- Corrected All Orders to include only open requests (Pending and Accepted).
- Restored History to include all closed orders: Completed, Declined and Cancelled.
- Clarified the empty-state descriptions for the two views.

## 0.7.2-alpha
- Changed All Orders to show every request that has not been completed yet.
- Changed History to show only orders with Completed status.
- Updated the empty-state text to explain that completed orders move from All Orders into History.

## 0.7.1-alpha
- Reworked the Orders entry form into a clearer two-row layout with a wider request-details field.
- Added a centered empty-inbox card with contextual messages for each order filter.
- Adjusted Orders list placement and empty-state scroll height to use the workspace more cleanly.

## 0.7.0-alpha
- Replaced font-based provider and service status bullets with colored circular textures masked by the built-in WoW portrait mask.
- Added a persistent local Orders inbox with manually entered customer requests.
- Added Pending, Accepted, and History order filters and Accept, Decline, Complete, and Cancel actions.
- Persisted local order records in SavedVariables and guarded status transitions.
- Kept online order delivery disabled until cross-client addon communication is confirmed.

## 0.6.9-alpha
- Redesigned Provider as a profile editor and public-listing preview.
- Added Available, Busy and Offline provider presence states with SavedVariables persistence.
- Migrated legacy provider enabled state into the new availability status without resetting profile details.
- Added a live local preview of enabled services and their configured prices.
- Updated the application header and Overview provider metric to reflect all three statuses.
- Clearly marked the provider preview as local until network discovery is implemented and tested.

## 0.6.8-alpha
- Redesigned Spellbook as bordered spell cards with icons, rank details and colored category labels.
- Added spellbook category counters for Food, Water and Portals.
- Redesigned Enchanting as recipe cards with larger icons, status colors, category/skill metadata and better spacing.
- Kept Known, Missing and All filters, search, recipe scanning and offer-price actions intact.

## 0.6.7-alpha
- Introduced a consistent bordered card style and dark custom input fields.
- Refreshed the Overview dashboard with clearer metric cards and profile/action panels.
- Redesigned Services as individual service cards with spell icons, availability state and focused price controls.
- Rebuilt Item Catalog with scrollable offer cards, spell icons, detection labels and selected category tabs.
- Preserved existing service and item offer settings and actions.

## 0.6.6-alpha
- Redesigned Item Catalog rows with spell icons, clear names and details, detection status, and spaced offer/price controls.
- Added a scrollable Item Catalog workspace so all rows remain accessible.
- Styled Food, Water and Portals category filters with the selected-tab highlight.
- Redesigned Spellbook detection rows with spell icons, rank details and colored service-category labels.
- Increased Spellbook row spacing and added scrolling for longer spell lists.

## 0.6.5-alpha
- Fixed overlapping recipe names and descriptions in the Enchanting catalogue by increasing row height and separating text areas.
- Vertically centered recipe icons and offer/price controls in the taller rows.

## 0.6.4-alpha
- Added in-game spell icons to Enchanting recipe rows when the client exposes the recipe spell texture.
- Added Conjure Food and Conjure Water rank icons using their WoW Forever spell IDs.
- Added destination-specific portal spell icons to the portal catalogue.
- Added a cached icon lookup with C_Spell, legacy GetSpellTexture and GetSpellInfo fallbacks.

## 0.6.3-alpha
- Added real cross-player addon-message registration using the MAGESVC prefix.
- Added a two-way WHISPER PING/PONG connectivity test via /ad test CharacterName.
- Added clear feedback for send errors, messaging lockdown and test timeouts.
- Kept marketplace discovery and order messaging disabled until the transport is verified in game.

## 0.6.2-alpha
- Highlighted the currently selected Known, Missing or All filter in the Enchanting catalogue.
- Removed the small marker glyph from the selected sidebar section while keeping its gold active state.

## 0.6.1-alpha
- Improved window movement with explicit header mouse-down and mouse-up handling.
- Disabled screen-edge clamping so the window can be positioned freely.
- Made the selected sidebar section more visible with a stronger gold background, accent stripe and border lines.
- Kept non-sidebar buttons centered while sidebar labels remain left-aligned.

## 0.6.0-alpha
- Replaced the top tab strip with a persistent left-hand navigation sidebar.
- Added live provider availability to the application header.
- Added a new Overview dashboard with provider, service, catalogue and Enchanting metrics.
- Added quick actions from the dashboard to the main management pages.
- Introduced a dark charcoal theme with restrained gold accents and custom flat buttons.
- Increased the main window workspace to make room for the new navigation layout.

## 0.5.1-alpha
- Fixed Open Enchanting to use the base profession ID returned by profession information.
- Kept the Enchanting catalogue visible after the Blizzard profession window closes.
- Saved the last successful Enchanting scan in ArcaneDeskDB, scoped to the current character, so the catalogue survives /reload without leaking across characters.
- Restored cached Known, Missing and All recipe lists while Enchanting is closed or the live recipe list is loading.

## 0.5.0-alpha
- Added a bundled local database of 226 Forever Enchanting recipes for skill 1–300.
- Compared the full local recipe catalogue against the character's learned recipe IDs.
- Added effect descriptions under each Enchanting recipe name using C_Spell.GetSpellDescription.
- Added fallback descriptions for recipe spells whose live description is unavailable.
- Extended Enchanting search to include descriptions, categories and English fallback names.
- Fixed learned=false handling when matching recipe names.
- Preserved existing per-recipe offer prices when migrating to stable recipe spell IDs.

## 0.4.2-alpha
- Added live search to the Enchanting tab.
- Search filters the selected Known, Missing or All list by recipe name, recipe ID or spell ID.
- Added Clear button and matching-result count.
- Fixed Enchanting OpenTradeSkill invocation to preserve the user hardware-event context.
- Kept Missing count unknown when the client cannot prove that the returned recipe list is complete.

## 0.4.1-alpha
- Added Known, Missing and All views to the Enchanting tab.
- Enabled display of learned and unlearned profession recipes before scanning.
- Added Open Enchanting and Rescan controls.
- Classified recipe rows by the client's learned field.
- Disabled offer and price controls for missing or unknown recipes.

## 0.4.0-alpha
- Added Forever spellbook scanner using C_SpellBook.
- Added automatic detection for Conjure Food, Conjure Water and city Portal spells.
- Added Spellbook tab with scan counts and detected service spells.
- Added learned Enchanting recipe discovery through C_TradeSkillUI.

## 0.3.0-alpha
- Added Item Catalog tab with Food, Water and Portal categories.
- Added offer/hide toggles and independent price text for every catalog entry.

## 0.2.0-alpha
- Added tabbed UI: Services, Provider, Orders and Settings.
- Added provider availability, display name and short note fields.
- Added SavedVariables persistence for provider and service settings.

## 0.1.0-alpha
- Initial project scaffold.
- Added addon loader and SavedVariables initialization.
- Added basic main window and slash commands.
