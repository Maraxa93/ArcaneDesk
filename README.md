# Mage Services

A modular, community-oriented Mage service addon for World of Warcraft: Forever.

## Current status

**0.4.0-alpha – spellbook detection and learned Enchanting recipes**

Includes:
- Services, Catalog, Spellbook, Enchanting, Provider, Orders and Settings tabs
- Automatic scan of the player spellbook through Forever's `C_SpellBook` API
- Detection of Conjure Food, Conjure Water and city portal spells
- Learned Enchanting recipe discovery through Forever's profession APIs
- Per-recipe Enchanting offer toggles and advertised price text
- Food, Water and Portal catalogue with per-item offers and prices
- SavedVariables persistence for provider settings, catalog entries and enchant offers
- `/mageservices` and `/msvc` slash commands

## Compatibility

The TOC targets interface `16001`, matching the reported WoW Forever 1.60.1 client. Forever runs the Retail 12.x engine on Classic content and uses Lua 5.1. API signatures are checked against the Forever-specific reference at https://docs.wowaddons.gg/guides/lua-api.

## Local installation

1. Place the folder named `MageServices` in the client's `Interface/AddOns` directory.
2. Confirm that `MageServices.toc` is directly inside that folder.
3. Restart the client, or type `/reload` if the addon is already installed.
4. Enable Mage Services in the AddOns list and type `/msvc`.

## Detection notes

- Spellbook scanning runs at login and after spellbook/recipe update events. The Spellbook tab also has a manual Rescan button.
- Food and water ranks are associated with catalogue entries when the spellbook exposes a rank label. If the client omits the rank string, the UI reports that the rank could not be resolved rather than guessing.
- Portal matching currently uses English spell names. Other client locales may show the spells in the Spellbook tab without matching a specific portal catalogue row yet.
- Enchanting discovery uses the profession skill-line and recipe APIs. If the character's profession data is not available yet, open the in-game Enchanting profession window and press Rescan.
- Spell detection is informational: it does not automatically prevent a user from manually selecting a catalogue item.

## Important limitations

- Provider profiles and prices are stored locally. They are not published to other players yet.
- The Orders tab is a placeholder. Cross-player discovery and order messaging are not implemented.
- Price values are descriptive text only; the addon does not collect gold, initiate trades, create portals or perform protected actions.
- The portal catalogue shows both factions' capitals. Only advertise portals the character can actually create.

## License

MIT – see `LICENSE`.
