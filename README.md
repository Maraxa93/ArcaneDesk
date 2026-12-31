# Mage Services

![Mage Services icon](assets/Mage-Services-Icon.svg)

A modular, community-driven service marketplace addon for **World of Warcraft: Forever**. Mage Services lets players publish profession and crafting offers, discover other providers, and manage service requests without leaving the game.

<sub>Current development version: **0.10.22-alpha** · WoW Forever interface **16001** · Lua **5.1**</sub>

## Features

### Provider profiles and services
- Set your provider status to **Available**, **Busy**, or **Offline**.
- Configure a public display name and provider note.
- Publish enabled services, profession services, catalogue items, and recipe offers with optional price text.
- Keep provider settings and offers in the character's SavedVariables.

### Provider Discovery
- Scan players through **Guild**, **Party**, **Raid**, and **Instance Chat** addon-message routes.
- Search a specific player directly through **Whisper**.
- Receive provider summaries with status, display name, note, learned professions, and active offers; Enchanting is prioritized in the compact offer summary so it remains visible alongside Mage utility offers.
- View discovered providers and their current availability.
- Provider heartbeat checks refresh availability and mark previously discovered providers offline when they stop responding.

Discovery works through communication routes available to the player. It is not yet a server-wide directory: players must be reachable through a supported route, or be searched directly.

### Online and local orders
- Create local orders for requests handled in person.
- Send online service requests directly to a discovered provider.
- Receive incoming online orders in the provider's Orders inbox.
- Show an on-screen notification for each new online order, with **Accept** and **Decline** actions and automatic dismissal after 12 seconds.
- Synchronize **Accept**, **Decline**, **Complete**, and **Cancel** status changes between both players.
- Notify customers when their online request is accepted, declined, completed or cancelled, including provider-unavailable responses.
- Review pending, active, and completed or declined order history.
- Record the actual gold received once when completing provider-side orders and view the total in Order History; recorded amounts cannot be edited, and amounts are manually entered and are not verified by the addon.
- Clear completed, declined, and cancelled history entries with a confirmation prompt; pending and accepted orders are preserved.
- Online order messages use direct addon-message whispers; both players need Mage Services installed and must be online.

### Profession and item catalogues
- Detect learned professions and inspect available recipe data.
- Configure profession services and prices.
- Browse the Food, Water, and Portal catalogues.
- Use secure **Make** buttons for supported learned spells. Casting remains a player action; the addon does not cast automatically.

### Enchanting
- Includes a local reference catalogue of **226 Forever Enchanting recipes** for client build `1.60.1.71619`, covering skill levels 1–300.
- Compare the local catalogue against recipes learned by the character.
- Filter **Known**, **Missing**, and **All** recipes.
- Search by recipe name, effect text, category, recipe ID, or spell ID.
- View recipe/effect details and configure offers and price text for recipes detected as learned.

## Communication test

Version 0.10.1-alpha adds an experimental custom-channel communication diagnostic:

```text
/msvc channeltest
```

Run it on two online clients that both have Mage Services installed. The test joins a temporary channel named `MageServicesTest`, broadcasts a probe, and automatically replies to probes from other Mage Services clients in that channel.

This is only a diagnostic. Custom-channel delivery has not yet been confirmed across WoW Forever clients, and it does **not** provide a global player directory. Existing Guild, Group, Instance, and direct Whisper discovery remain separate.

## Commands

| Command | Description |
|---|---|
| `/msvc` or `/mageservices` | Open or close the addon |
| `/msvc reset` | Reset the main window position |
| `/msvc test CharacterName` | Test direct addon-message communication with a player |
| `/msvc channeltest` | Test custom-channel addon-message communication |
| `/msvc help` | Show available commands |

## Compatibility

- **Game:** WoW Forever
- **Interface:** `16001`
- **Reported client build:** `1.60.1.71619`
- **Lua:** `5.1`

The addon targets Forever's modern Mainline-style UI and API family. Some communication features depend on the routes and APIs enabled by the server/client build.

## Development checks

Run the Lua 5.1 unit tests from the repository root with:

```bash
lua5.1 tests/run.lua
```

The test suite covers provider-summary generation, remote-order deduplication, acknowledgement validation, reload recovery, buyer status notifications, gold-receipt validation, immutable receipts, order-history clearing and totals, status transitions and send-failure rollback. It complements, but does not replace, a live test with two WoW clients.

## Installation

1. Download the latest ZIP from the [Mage Services repository](https://github.com/Maraxa93/MageServices).
2. Extract the `MageServices` folder into `Interface/AddOns`.
3. Make sure `MageServices.toc` is directly inside the `MageServices` folder.
4. Restart the game or type `/reload`.
5. Enable **Mage Services** in the AddOns list and type `/msvc`.

## Important notes and current limitations

- Mage Services is an **alpha** project. Features should be tested in-game before relying on them.
- There is no central server or persistent global registry of addon users. Discovery currently uses in-game addon-message routes.
- The custom-channel diagnostic is experimental; a successful local send does not by itself prove that another client received it.
- Prices are descriptive text only. The addon does not collect gold, initiate trades, or process payments.
- Online order status is synchronized directly between the two clients; it is not backed by a central service.
- Portal and crafting offers should only be enabled for services and recipes the character can actually provide.

## Data references

- [Forever Enchanting catalogue](https://wowforevertalents.com/professions/enchanting/)
- [CraftPath Forever Enchanting data](https://github.com/GYPM4H/CraftPath)

## License

MIT — see [LICENSE](LICENSE).
