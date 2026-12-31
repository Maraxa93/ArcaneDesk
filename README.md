# Mage Services

A modular, community-oriented Mage service addon for World of Warcraft: Forever.

## Current status

**0.2.0-alpha – provider profile and service configuration**

Includes:
- Movable main window with Services, Provider, Orders and Settings tabs
- Provider availability toggle and display name
- Short provider note
- Enable/disable controls for Food & Water, Portals and Enchanting
- Per-service advertised price text saved in SavedVariables
- Migration from the original 0.1.0-alpha profile format
- `/mageservices` and `/msvc` slash commands

The Orders tab is an informational placeholder. Cross-player discovery, order delivery and addon-message transport are not implemented yet.

## Compatibility

The TOC targets interface `16001`, matching the client's reported 1.60.1 interface. WoW Forever uses the modern Mainline UI/API family and Lua 5.1. Check the live Forever API reference before relying on newer functions: https://docs.wowaddons.gg/guides/lua-api.

## Local installation

1. Extract the `MageServices` folder into the WoW Forever `Interface/AddOns` directory.
2. Restart the game, or type `/reload` if the folder is already present.
3. Enable Mage Services in the AddOns list.
4. Type `/msvc` or `/mageservices` to open the window.

## Development notes

- Provider and service settings are saved locally in the account-wide SavedVariables file.
- Price values are descriptive text only; the addon does not collect gold or perform trades.
- The provider availability toggle is local only. It does not advertise the profile to other players.
- Communication remains disabled until the current Forever build's addon-message API and channel rules have been tested in-game.
- The addon uses Lua 5.1 syntax.

## License

MIT – see `LICENSE`.
