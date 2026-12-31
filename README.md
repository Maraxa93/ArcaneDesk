# Mage Services

A modular, community-oriented Mage service addon for WoW Forever.

## Current status

**Alpha 0.1.0 – initial scaffold**

Includes:
- Addon loader and SavedVariables initialization
- Basic movable main window
- `/mageservices` and `/msvc` slash commands
- Placeholder modules for Food & Water, Portals, and Enchanting
- Reserved addon-message protocol prefix (transport is not implemented)

## Compatibility

The initial `.toc` targets Interface `16001`, based on the client information supplied during development. In-game API compatibility must be tested before public release.

## Local installation

1. Copy the `MageServices` folder into the WoW Forever `Interface/AddOns` directory.
2. Restart the game or use `/reload`.
3. Enable Mage Services in the AddOns list.
4. Type `/mageservices` or `/msvc`.

## Development

No external server is planned for the initial version. Player discovery and order messaging will be implemented only after validating the client-supported addon communication APIs and restrictions.

## License

MIT – see `LICENSE`.
