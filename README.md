# Mage Services

A modular, community-oriented Mage service addon for World of Warcraft: Forever.

## Current status

**0.4.1-alpha – Known and Missing Enchanting recipe views**

Includes:
- Services, Catalog, Spellbook, Enchanting, Provider, Orders and Settings tabs
- Automatic scan of the player spellbook through Forever's `C_SpellBook` API
- Detection of Conjure Food, Conjure Water and city portal spells
- Enchanting recipe scan with separate Known, Missing and All views
- Explicit Open Enchanting and Rescan controls
- Enables both learned and unlearned recipes in the open profession list before scanning
- Offer toggles and advertised prices only for recipes marked learned
- Food, Water and Portal catalogue with per-item offers and prices
- SavedVariables persistence for provider settings, catalog entries and enchant offers
- `/mageservices` and `/msvc` slash commands

## Compatibility

The TOC targets interface `16001`, matching the reported WoW Forever 1.60.1 client. Forever uses the Retail UI/API family on Classic content and Lua 5.1. API signatures are checked against the Forever-specific reference at https://wowaddons.gg/forever-api/C_TradeSkillUI.

## Local installation

1. Place the folder named `MageServices` in the client's `Interface/AddOns` directory.
2. Confirm that `MageServices.toc` is directly inside that folder.
3. Restart the client, or type `/reload` if the addon is already installed.
4. Enable Mage Services in the AddOns list and type `/msvc`.

## Enchanting scan notes

- Click **Open Enchanting** in the Enchanting tab to open your learned profession.
- The scanner enables both learned and unlearned recipe visibility, then reads the profession's recipe list.
- **Known** contains recipes whose `learned` field is true.
- **Missing** contains recipes whose `learned` field is false.
- **All** shows every recipe returned by the client, including records whose learned state is unknown.
- A Missing count of `?` means the active client did not provide a complete list of unlearned recipes. In that case the addon will not claim that the missing list is complete.
- Offers and advertised prices are available only for learned enchants.

## Other detection notes

- Spellbook scanning runs at login and after spellbook/recipe update events. The Spellbook tab also has a manual Rescan button.
- Food and water ranks are associated with catalogue entries when the spellbook exposes a rank label. If the client omits the rank string, the UI reports that the rank could not be resolved rather than guessing.
- Portal matching currently uses English spell names. Other client locales may show the spells in the Spellbook tab without matching a specific portal catalogue row yet.

## Important limitations

- Provider profiles and prices are stored locally. They are not published to other players yet.
- The Orders tab is a placeholder. Cross-player discovery and order messaging are not implemented.
- Price values are descriptive text only; the addon does not collect gold, initiate trades, create portals or perform protected actions.
- The portal catalogue shows both factions' capitals. Only advertise portals the character can actually create.

## License

MIT – see `LICENSE`.
