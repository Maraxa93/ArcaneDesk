# Mage Services

**A service marketplace addon for World of Warcraft: Forever.**

Mage Services helps players advertise in-game services, discover other providers, manage customer requests, and keep track of orders — all from an in-game interface.

> **Current release: 0.10.1-alpha**  
> This project is in active alpha development. Features and communication routes may change as they are tested on WoW Forever.

[![Version](https://img.shields.io/badge/version-0.10.1--alpha-c89b58)](https://github.com/Maraxa93/MageServices)
[![Client](https://img.shields.io/badge/client-WoW%20Forever-7656a8)](https://github.com/Maraxa93/MageServices)
[![Lua](https://img.shields.io/badge/Lua-5.1-blue)](https://www.lua.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

## What it does

Mage Services brings provider profiles, service listings, discovery and order management together in one addon.

### Provider profiles and service listings
- Set a public display name, provider note and availability status: **Available**, **Busy** or **Offline**.
- Advertise Mage services, learned professions and supported catalogue items.
- Configure prices for individual services and offers.
- Preview the information other players receive when they discover your provider profile.

### Provider discovery
- Scan your **Guild**, **Party**, **Raid** or **Instance** group for Mage Services providers.
- Search for a specific player with a direct **Whisper** scan.
- Review a discovered provider's status, professions, note and advertised offers.
- Use a discovered provider's entry to start an online service request.
- Provider results are session-based; they are not a permanent server-wide directory.

### Online orders
- Send service requests directly to another discovered provider.
- Receive incoming requests in the Orders workspace.
- Providers can **Accept**, **Decline**, **Complete** or **Cancel** requests.
- Customers can cancel their own pending or accepted requests.
- Order receipt and status changes are synchronized between the two clients over direct addon-message whispers.
- Existing local/manual orders remain available alongside online orders.

### Professions and item catalogue
- Detect learned professions and scan profession skill and recipe data exposed by the client.
- Browse cached profession recipes with Known, Missing and All views where supported.
- Configure individual profession and recipe offers.
- Manage the Enchanting reference catalogue, including recipe search and learned-recipe comparison.
- Browse Mage Food, Water and Portal catalogue entries.
- Use secure **Make** buttons for supported learned Mage spells. The addon does not cast spells automatically.

## Communication and discovery limits

The current discovery implementation uses WoW addon-message routes for Guild, Party, Raid, Instance and direct Whisper scans. A scan can only find clients reachable through the selected route.

A **custom-channel communication diagnostic** is included in 0.10.1-alpha:

```text
/msvc channeltest
```

It attempts to join a temporary channel named `MageServicesTest`, broadcasts a test ping and waits for replies from other Mage Services clients in that same channel. This is a diagnostic only. **A server-wide public provider directory is not enabled yet**; custom-channel delivery must first be confirmed on live WoW Forever clients.

## Installation

1. Download the [latest Mage Services ZIP](https://github.com/Maraxa93/MageServices/archive/refs/heads/main.zip).
2. Extract the archive.
3. Place the `MageServices` folder in your WoW Forever client's `Interface/AddOns` directory.
4. Make sure `MageServices.toc` is directly inside the `MageServices` folder.
5. Enable **Mage Services** in the AddOns list and reload the UI with `/reload`.

Open or close the addon with:

```text
/msvc
```

## Commands

| Command | Description |
|---|---|
| `/msvc` | Open or close Mage Services |
| `/msvc reset` | Reset the main window to the center of the screen |
| `/msvc test CharacterName` | Test direct addon-message communication with a player |
| `/msvc channeltest` | Test addon-message communication through the temporary custom channel |
| `/msvc help` | Show available commands |

## Compatibility

- **Game:** World of Warcraft: Forever
- **Interface:** `16001`
- **Tested client build:** `1.60.1.71619`
- **Lua:** `5.1`

The addon uses the modern UI and API family exposed by the Forever client. Compatibility with other WoW clients or interface builds is not guaranteed.

## Data and privacy notes

- Provider settings, offers, recipe caches and order history are stored locally using SavedVariables.
- Discovery results are held for the current session.
- Online order and provider communication use WoW addon messages; the addon does not use an external account or web service.
- Advertised prices are informational. Mage Services does not collect gold, initiate trades or complete transactions for players.
- The addon does not automatically cast spells or perform protected actions.

## Development

Mage Services is being developed and tested in small alpha releases. The [changelog](CHANGELOG.md) records changes between versions. Lua syntax is checked with GitHub Actions; in-game behavior still requires testing on WoW Forever clients.

Feedback, bug reports and feature suggestions are welcome through [GitHub Issues](https://github.com/Maraxa93/MageServices/issues).

## Data references

- [WoW Forever Enchanting reference](https://wowforevertalents.com/professions/enchanting/)
- [CraftPath Forever Enchanting data](https://github.com/GYPM4H/CraftPath)

## License

MIT. See [LICENSE](LICENSE).
