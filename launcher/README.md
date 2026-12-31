# Slop Launcher

**[Open the live catalog](https://j45k4.github.io/gameslop/)**

Search by title, genre or arena. Press `/` to focus the search box. Choose
a starting arena and press **Play now**. The heart saves a game in
**Favorites**. Both choices stay in local browser storage when available.
The catalog only fetches the game's WebAssembly when you open it.

[Laituri 09](../laituri09/README.md) runs its solo matches locally in the
browser. Use its desktop downloads for direct multiplayer.

## Build and test

On Linux x86-64 or WSL, install Git, GNU patch, the latest
[Flexscript compiler and SDK](https://github.com/J45k4/flexscript/blob/master/docs/upgrade.md#installing-040)
and [Bun](https://bun.sh/) for the WebAssembly test runner. From the root
of this repository run

```sh
mkdir -p launcher/build
export FLEXSCRIPT_LIB="$(flexscript --print-sdk)"
flexscript launcher/build.flex -o launcher/build/make
launcher/build/make test
```

The first build fetches the [locked engine](../laituri09/flexscript.lock)
into `laituri09/flexscript/`. If you already have a different SDK checkout
there, move it aside first. The web build stages the SDK's Wasm overlay in
a temporary directory so the native build can use the same checkout.
The [WebGL adapter patch](../laituri09/web/webgl.patch) lets the SDK
use its software renderer when Chromium emulates WebGL with SwiftShader.

Serve `launcher/build/site/` over HTTP with a static file server. For
example, run `bunx serve launcher/build/site` and open the printed URL.
All site paths are relative so the same output works under `/gameslop/`.
Rebuild with `launcher/build/make` to skip the tests.

[Library tests](tests/library.flex) exercise multiple game records, filters,
invalid arena choices and saved settings. [Game tests](../laituri09/tests/web.flex)
run the browser simulation in WebAssembly and check all six modes, arena
changes, rendering packets, sound, touch input and pausing. The
[Pages workflow](../.github/workflows/pages.yml) runs both suites on pull
requests and publishes the tested directory from `master`.

## Register another game

1. Give the game its own top-level directory. In its `catalog.flex`, call
   `game` with the directory name and search metadata, then `publish_game`.
   [Laituri 09's entry](../laituri09/catalog.flex) shows the format.
2. Add optional `arena` and `download` calls between them. The arena index
   is passed in `?arena=0`, `?arena=1` and so on. Desktop downloads use the
   release tag in the game's `VERSION` file.
3. Put the short player guide in `web/guide.html`. Provide `web` and
   `web-test` targets in the game's `build.flex`. They should produce a
   self-contained `build/web/` with `index.html`, `game.wasm`,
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
