# Gameslop

**[Open Slop Launcher →](https://j45k4.github.io/gameslop/)**

Browse the games, pick an arena and play in the browser. The launcher remembers your favorites and arena choices on this device.

[![Laituri 09 — open Slop Launcher](laituri09/assets/cover.webp)](https://j45k4.github.io/gameslop/)

### Laituri 09

[Play solo](https://j45k4.github.io/gameslop/laituri09/) · [Play together](https://j45k4.github.io/gameslop/laituri09/?multiplayer=1) · [Desktop downloads](https://github.com/J45k4/gameslop/releases/latest) · [Player guide](laituri09/README.md)

A first-person shooter with five arenas, a shooting range and six solo modes. The menus are in Finnish. Press **Enter** to start, use **WASD** and the mouse to move and aim, and press **Esc** to pause. On a phone, turn it sideways and tap **Aloita**. The launcher's **How to play** guide explains the controls and modes in English.

**Browser multiplayer** supports six players, duels and three-player co-op against bots. Choose **Multiplayer**, create an invite and send the link privately to one friend. They open it and send you their reply code. Paste it, click **Connect** and then **Start match**. Create a fresh invite for each additional friend.

The host runs the game in their browser. Keep the tab open. Some networks block direct WebRTC connections. The desktop builds use separate [TCP rooms](laituri09/README.md#työpöytäversio).

## Development

The [launcher](launcher/README.md) and [game](laituri09/) are built with [Flexscript](https://github.com/J45k4/flexscript). GitHub Actions compiles the browser versions to WebAssembly, runs tests and publishes the static site to GitHub Pages.
