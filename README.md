# Gameslop

**[Open Slop Launcher →](https://j45k4.github.io/gameslop/)**

Browse the games and play in the browser. The launcher remembers your favorites and each game's arena choice on this device.

[![Laituri 09 — open Slop Launcher](laituri09/assets/cover.webp)](https://j45k4.github.io/gameslop/)

### Laituri 09

[Play solo](https://j45k4.github.io/gameslop/laituri09/) · [Play together](https://j45k4.github.io/gameslop/laituri09/?multiplayer=1) · [Desktop downloads](https://github.com/J45k4/gameslop/releases/latest) · [Player guide](laituri09/README.md)

A first-person shooter with five arenas, a shooting range and six solo modes. The menus are in Finnish. Press **Enter** to start, use **WASD** and the mouse to move and aim, and press **Esc** to pause. On a phone, turn it sideways and tap **Aloita**. The launcher's **How to play** guide explains the controls and modes in English.

**Browser multiplayer** supports six players, duels and three-player co-op against bots. Choose **Multiplayer**, create an invite and send the link privately to one friend. They open it and send you their reply code. Paste it, click **Connect** and then **Start match**. Create a fresh invite for each additional friend.

The host runs the game in their browser. Keep the tab open. Some networks block direct WebRTC connections. The desktop builds use separate [TCP rooms](laituri09/README.md#työpöytäversio).

[![Holy War — Rain Spire](holywar/assets/cover.webp)](https://j45k4.github.io/gameslop/holywar/)

### Holy War

[Play Rain Spire](https://j45k4.github.io/gameslop/holywar/) · [Player guide](holywar/README.md) · [Game source](https://github.com/J45k4/holywar)

Land with your squad in the Battle of Enfeil. Cross the shield, plant a charge and get clear before the spire falls. This single-player mission uses a keyboard and mouse. Press **Enter** to deploy or **K** to practise the blade encounter.

[![WizardWars — open Slop Launcher](wizardwars/assets/cover.webp)](https://j45k4.github.io/gameslop/)

### WizardWars

[Play solo](https://j45k4.github.io/gameslop/wizardwars/) · [Player guide](wizardwars/README.md) · [Game source](https://github.com/puppycorp/wizardwars)

Choose one of four arenas and duel a wizard, fight waves of enemies or explore the castle in Sandbox. Open **Practice** for unlimited retries. Press **P** to change your sparring partner and **Enter** to reset the drill. Matches in the launcher run locally in your browser.

[![Setaworld on Palm Strand](setaworld/assets/cover.webp)](https://j45k4.github.io/gameslop/setaworld/)

### Setaworld

[Play Setaworld](https://j45k4.github.io/gameslop/setaworld/) · [Player guide](setaworld/README.md)

Explore Port Seta on foot or behind the wheel. Press **E** to take the orange coupe, **M** for the city map or **F** to choose a race, a delivery, a dock raid or a shooting challenge. Setaworld is single-player.

## Development

The [launcher](launcher/README.md) and all four games use [Flexscript](https://github.com/J45k4/flexscript). GitHub Actions compiles the browser versions to WebAssembly, runs tests and publishes the static site to GitHub Pages.
