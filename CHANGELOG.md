# Changelog

## 0.4.1-alpha
- Added Known, Missing and All views to the Enchanting tab.
- Enabled display of learned and unlearned profession recipes before scanning.
- Added Open Enchanting and Rescan controls.
- Classified recipe rows by the client's `learned` field.
- Disabled offer and price controls for missing or unknown recipes.
- Added completeness messaging so a known-only list is not presented as a full missing-recipe list.

## 0.4.0-alpha
- Added Forever spellbook scanner using C_SpellBook.
- Added automatic detection for Conjure Food, Conjure Water and city Portal spells.
- Added Spellbook tab with scan counts and detected service spells.
- Added learned Enchanting recipe discovery through C_TradeSkillUI.
- Added Enchanting catalogue with independent offer toggles and prices.
- Added SavedVariables storage for per-recipe Enchanting offers.
- Added rescan controls and automatic refresh on spellbook/profession update events.

## 0.3.0-alpha
- Added Item Catalog tab with Food, Water and Portal categories.
- Added offer/hide toggles and independent price text for every catalog entry.
- Added Classic food and water conjure ranks and faction capital portal destinations.
- Added SavedVariables persistence and profile migration for per-item catalog settings.
- Clarified that catalog entries were provider-selected and not yet spellbook-validated.

## 0.2.0-alpha
- Added tabbed UI: Services, Provider, Orders and Settings.
- Added provider availability, display name and short note fields.
- Added enable/disable controls for Food & Water, Portals and Enchanting.
- Added per-service advertised price fields and SavedVariables persistence.
- Added migration from the 0.1.0-alpha profile structure.
- Clarified that player discovery and order messaging are not active.

## 0.1.0-alpha
- Initial project scaffold.
- Added addon loader and SavedVariables initialization.
- Added basic main window and slash commands.
- Added placeholder service modules.
