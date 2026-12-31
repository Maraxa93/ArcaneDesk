# Mage Services

A modular, community-oriented Mage service addon for World of Warcraft: Forever.

## Current status

**0.3.0-alpha – item and portal catalogue**

Includes:
- Services, Item Catalog, Provider, Orders and Settings tabs
- Provider display name, note and local availability setting
- Food catalogue: Conjured Muffin through Conjured Cinnamon Roll
- Water catalogue: Conjured Water through Conjured Crystal Water
- Portal destinations for the six faction capital cities
- Per-item offer toggles and advertised price text
- All selections and prices saved in SavedVariables
- Migration from earlier 0.1.x profile data
- `/mageservices` and `/msvc` slash commands

## Compatibility

The TOC targets interface `16001`, matching the reported WoW Forever 1.60.1 client. The addon uses Lua 5.1 and the modern UI API family. Check the live API reference at https://docs.wowaddons.gg/guides/lua-api.

## Local installation

1. Place the folder named `MageServices` in the client's `Interface/AddOns` directory.
2. Confirm that `MageServices.toc` is directly inside that folder.
3. Restart the client, or type `/reload` if the addon is already installed.
4. Enable Mage Services in the AddOns list and type `/msvc`.

## Important limitations

- Catalog entries are manually selected by the provider; the addon does not yet inspect the spellbook or verify that a character knows the selected spell.
- Provider settings are local to the character/account SavedVariables and are not advertised to other players yet.
- The Orders tab is a placeholder. No addon messages, discovery, orders, whispers or trades are sent by this release.
- Price values are descriptive text only; the addon does not collect gold or perform protected actions.
- Portal catalogue shows both factions' capitals. Providers should only advertise destinations they can actually create.

## License

MIT – see `LICENSE`.
