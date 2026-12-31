# Mage Services

A modular, community-oriented Mage service addon for World of Warcraft: Forever.

## Current status

**0.4.2-alpha – Enchanting search and provider recipe filtering**

Includes:
- Services, Catalog, Spellbook, Enchanting, Provider, Orders and Settings tabs
- Live search in the Enchanting tab by recipe name, recipe ID or spell ID
- Search works within the selected Known, Missing or All view
- Clear button for the search field
- Automatic scan of the player spellbook through Forever's `C_SpellBook` API
- Detection of Conjure Food, Conjure Water and city portal spells
- Enchanting recipe scan with separate Known, Missing and All views where the client provides learned-state data
- Explicit Open Enchanting and Rescan controls
- Per-recipe offer toggles and advertised prices for recipes marked learned
- SavedVariables persistence for provider settings, catalog entries and enchant offers

## Compatibility

The TOC targets interface `16001`, matching the reported WoW Forever 1.60.1 build 71619. The addon uses Lua 5.1 and the Forever-specific modern UI/API family.

## Local installation

1. Place the folder named `MageServices` in the client's `Interface/AddOns` directory.
2. Confirm that `MageServices.toc` is directly inside that folder.
3. Restart the client, or type `/reload` if the addon is already installed.
4. Enable Mage Services in the AddOns list and type `/msvc`.

## Enchanting notes

- Click **Open Enchanting** in the Enchanting tab to open the profession UI.
- Search filters the currently selected Known, Missing or All view immediately.
- The current client recipe list may not contain every unlearned recipe. When the API cannot provide a complete unlearned list, the Missing count stays `?` rather than reporting a false zero.
- A complete Forever reference catalogue is being prepared separately so missing recipes can be computed by comparing the full recipe database against the character's learned recipes.

## Other notes

- Provider profiles and prices are stored locally. They are not published to other players yet.
- The Orders tab is a placeholder. Cross-player discovery and order messaging are not implemented.
- Price values are descriptive text only; the addon does not collect gold, initiate trades or perform protected actions.
- The portal catalogue shows both factions' capitals. Only advertise portals the character can actually create.

## License

MIT – see `LICENSE`.
