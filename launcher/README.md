# Slop Launcher

**[Open the live catalog](https://j45k4.github.io/gameslop/)**

Search by title, genre or arena. Press `/` to focus the search box. Choose
a starting arena if available and press **Play now**. The heart saves a game in
**Favorites**. Both choices stay in local browser storage when available.
The catalog only fetches the game's WebAssembly when you open it.

[Laituri 09](../laituri09/README.md) runs solo matches locally and supports
[WebRTC multiplayer](https://j45k4.github.io/gameslop/laituri09/?multiplayer=1).
Pick a starting arena, choose **Multiplayer** and send a separate invite
to each friend. Paste the reply from each one before creating the next link.

[Holy War](../holywar/README.md) opens the single-player **Rain Spire**
mission. You can search for either title. Use a keyboard and mouse in a
desktop browser with WebGPU or WebGL 2.

[WizardWars](../wizardwars/README.md) runs its solo matches and practice
drills in the browser. Choose a starting map, then select **Play solo**
or **Practice** in the game. Modes with their own map ignore this selection.

[Setaworld](../setaworld/README.md) opens a single-player city. Choose
**Play now** to explore Port Seta, then press **E** beside the orange coupe
or **F** to start a job. The game has its own [SDK lock](../setaworld/flexscript.lock)
and [browser playtest](../setaworld/tests/browser.flex).

## Build and test

On Linux x86-64 or WSL, install Git, gzip, GNU patch, the latest
[Flexscript compiler and SDK](https://github.com/J45k4/flexscript/blob/master/docs/upgrade.md#installing-040)
and [Bun](https://bun.sh/) for the WebAssembly test runner. WizardWars'
upstream asset tools also need Python 3, NumPy, Pillow and Fontconfig with
sans and serif fonts. The [Pages workflow](../.github/workflows/pages.yml)
lists the Ubuntu packages. From the root of this repository run

```sh
mkdir -p launcher/build
export FLEXSCRIPT_LIB="$(flexscript --print-sdk)"
flexscript launcher/build.flex -o launcher/build/make
launcher/build/make test
```

The first Laituri 09 build fetches the [locked engine](../laituri09/flexscript.lock)
into `laituri09/flexscript/`. If you already have a different SDK checkout
there, move it aside first. The build uses a temporary SDK tree for the
renderer patch and the Wasm overlay, keeping the checkout clean.
The [WebGL adapter patch](../laituri09/web/webgl.patch) lets the SDK
use its software renderer when Chromium emulates WebGL with SwiftShader.

The [source checkout helper](upstream.flex) fetches
[Holy War](../holywar/holywar.lock) and [WizardWars](../wizardwars/wizardwars.lock)
into their own ignored build directories. Both build against the
[locked SDK](flexscript.lock) cached in `launcher/build/`. Each checkout
is shallow, sparse and reused until its commit ID changes.
The [mission test](../holywar/tests/web.flex) runs deployment, movement,
pause, resume and the ridge drill in WebAssembly. The
[WizardWars test](../wizardwars/tests/web.flex) exercises the solo clock,
all supported map and mode combinations, movement and practice controls.

Serve `launcher/build/site/` over HTTP with a static file server. For
example, run `bunx serve launcher/build/site` and open the printed URL.
All site paths are relative so the same output works under `/gameslop/`.
Rebuild with `launcher/build/make` to skip the tests.

[Library tests](tests/library.flex) exercise multiple game records, filters,
invalid arena choices and saved settings. [Game tests](../laituri09/tests/web.flex)
run the browser simulation in WebAssembly and check all six modes, arena
changes, rendering packets, sound, touch input, pausing and multiplayer
protocol errors. Before publishing from `master`, Pages runs the
[Chromium catalog tests](tests/browser.flex) for WizardWars and Holy War,
then plays a WebRTC match in Laituri 09.
To repeat the browser tests after building, run these commands from the root.

```sh
laituri09/build/flex launcher/tests/browser.flex -o launcher/build/test-catalog
launcher/build/test-catalog chromium launcher/build/site/index.html
laituri09/build/flex laituri09/tests/browser.flex -o launcher/build/test-browser
launcher/build/test-browser chromium launcher/build/site/laituri09/index.html
export FLEXSCRIPT_LIB="$PWD/setaworld/build/flexscript-$(cat setaworld/flexscript.lock)"
setaworld/build/flex setaworld/tests/browser.flex -o setaworld/build/test-browser
setaworld/build/test-browser chromium launcher/build/site/index.html
```

## Register another game

1. Give the game its own top-level directory. In its `catalog.flex`, call
   `game` with the directory name and search metadata, then `publish_game`.
   [Laituri 09's entry](../laituri09/catalog.flex) shows the format.
   For a self-contained HTML file with embedded WebAssembly, call
   `publish_embedded_game` as in [Holy War](../holywar/catalog.flex).
2. Add optional `arena`, `multiplayer()` and `download` calls between them.
   The Multiplayer button opens the game with `?multiplayer=1`.
   The arena index is passed in `?arena=0`, `?arena=1` and so on. Desktop downloads use the
   release tag in the game's `VERSION` file.
3. Put the short player guide in `web/guide.html`. Provide `web` and
   `web-test` targets in the game's `build.flex`. They should produce a
   self-contained `build/web/` with `index.html`, `game.wasm` (unless embedded),
   `assets/cover.webp`, `assets/title.svg` and one
   `assets/arena-N.webp` per arena.
4. Import the entry and call it in [games.flex](games.flex). Include the
   directory in both Pages workflow path filters. Run the tests and open
   the game from the built catalog.

The [build driver](build.flex) renders the HTML templates from Flexscript
metadata. [library.flex](library.flex) handles filtering, favorites and
arena selection in WebAssembly. The HTML adapters connect these modules
to browser APIs such as the DOM, local storage, canvas, audio and input.
The launcher bundles [Inter](assets/Inter-OFL.txt) locally.
