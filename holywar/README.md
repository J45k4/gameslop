# Holy War

**[Play Rain Spire](https://j45k4.github.io/gameslop/holywar/)** · [Slop Launcher](https://j45k4.github.io/gameslop/) · [Upstream project](https://github.com/J45k4/holywar)

Rain Spire is a single-player mission set in the Battle of Enfeil. Use a
keyboard and mouse in a desktop browser with WebGPU or WebGL 2 and gzip
decompression. The descent and explosion include flashes and camera shake.

## Destroy the spire

1. Click or press **Enter** to deploy. Press **Enter** again to skip the descent.
2. Move with **WASD**, look with the mouse, sprint with **Shift** and jump with **Space**. Sidestep the cannon bursts. The shield deflects gunfire, so walk through it.
3. Stand in the blue ring directly under the spire and hold **E** for 1.5 seconds. Sprint at least 14 metres away before the seven-second fuse expires.
4. Follow your squad. Hold the right mouse button to block, then release it and hold the left button for a slow thrust. From the title screen, **K** starts the blade drill and **Shift + K** skips to the last climb.

Press **Esc** to pause, **Enter** to resume, **M** to mute and **F** for fullscreen.

## Build and update

Follow the [launcher build instructions](../launcher/README.md#build-and-test)
to build all three games. For just Holy War, run these commands from this folder
on Linux x86-64 with Git, gzip, Flexscript and Bun installed.

```sh
mkdir -p build
export FLEXSCRIPT_LIB="$(flexscript --print-sdk)"
flexscript build.flex -o build/make
build/make web-test
```

Open `build/web/index.html` directly for offline play. The game, engine,
textures, meshes and sounds are embedded in that file. Only the launcher
uses the separate cover and title images.

[build.flex](build.flex) uses the [shared checkout tool](../launcher/upstream.flex)
to fetch the game's `game/` and `assets/` directories without the CAD and
video archives. Local builds reuse the game in `build/` and the compiler
source in `../launcher/build/` while the pins stay the same. A fresh Pages
runner fetches them again. Players download the packed HTML when they press **Play now**.

The compiler builds the upstream `game/web.flex` with the SDK's Wasm overlay.
The [packer](web/pack.flex) uses the upstream browser template and input
adapter.

To pick up a new public build, update [holywar.lock](holywar.lock) with
the full commit ID from [J45k4/holywar](https://github.com/J45k4/holywar).
Update [the shared SDK lock](../launcher/flexscript.lock) with the matching current
[Flexscript](https://github.com/J45k4/flexscript) commit. Rebuild and
play the mission from the catalog before publishing. The lock files keep
the build reproducible between updates.

The [cover](assets/cover.webp) is a WebP copy of the project's
[five-cannon concept art](https://github.com/J45k4/holywar/blob/31af8ca7432c4f53ef1c254ca87a333d306b9e3f/concept/invasion-five-cannons.png).
