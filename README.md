# Mage Services

A modular, community-oriented Mage service addon for World of Warcraft: Forever.

## Current status

**0.5.0-alpha – complete local Enchanting catalogue with effects**

Includes:
- Services, Catalog, Spellbook, Enchanting, Provider, Orders and Settings tabs
- Local reference database of 226 Forever Enchanting recipes for interface build 1.60.1.71619 (Enchanting skill 1–300)
- Comparison of the local catalogue against the character's learned Enchanting recipes
- Known, Missing and All views
- Effect descriptions under recipe names, requested from the live client with `C_Spell.GetSpellDescription`
- Fallback descriptions for recipe spells where the client returns no description
- Live search by localized/English recipe name, effect text, category, recipe ID and spell ID
- Per-recipe offer toggles and advertised prices for recipes marked learned
- SavedVariables persistence for provider settings, catalog entries and enchant offers
- Automatic Mage spellbook scanning through Forever's `C_SpellBook` API
- `/mageservices` and `/msvc` slash commands

## Compatibility

The TOC targets interface `16001`, matching the reported WoW Forever 1.60.1 build 71619. The addon uses Lua 5.1 and Forever's modern Mainline UI/API family.

## Local installation

1. Place the folder named `MageServices` in the client's `Interface/AddOns` directory.
2. Confirm that `MageServices.toc` is directly inside that folder.
3. Restart the client, or type `/reload` if the addon is already installed.
4. Enable Mage Services in the AddOns list and type `/msvc`.

## Enchanting catalogue notes

- The bundled catalogue contains 226 entries from the Forever Enchanting reference for build `1.60.1.71619`, covering recipe skill requirements through 300.
- Entries include direct equipment enchants and related Enchanting crafts such as rods, wands and oils.
- Recipe spell IDs are used as stable keys. The UI asks the client for the localized spell name and description at runtime.
- The Known/Missing comparison uses the complete local catalogue against the recipe IDs and learned flags exposed by the open profession window. Where the client returns no learned flag, the addon uses presence in the learned recipe list as the signal.
- Search matches name, English fallback name, effect description, category and IDs.
- Offers and price fields are enabled only for recipes detected as learned.

## Other notes

- Provider profiles and prices are stored locally. They are not published to other players yet.
- The Orders tab is a placeholder. Cross-player discovery and order messaging are not implemented.
- Price values are descriptive text only; the addon does not collect gold, initiate trades or perform protected actions.
- The portal catalogue shows both factions' capitals. Only advertise portals the character can actually create.

## Data references

- Forever Enchanting catalogue: https://wowforevertalents.com/professions/enchanting/
- Recipe ID/name cross-reference: CraftPath's Forever Enchanting data, https://github.com/GYPM4H/CraftPath

## License

MIT – see `LICENSE`.
