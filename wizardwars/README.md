# WizardWars

**[Play solo](https://j45k4.github.io/gameslop/wizardwars/)** · [Slop Launcher](https://j45k4.github.io/gameslop/) · [Upstream project](https://github.com/puppycorp/wizardwars)

WizardWars runs in a WebGL 2 browser. Choose a starting map in Slop
Launcher, press **Play now** and select a mode. **Player settings** lets
you change your loadout. Press **Play solo** to enter the arena.

## Your first match

- **Duel** puts you up against a bot. Win three rounds to take the match.
- **Practice** gives you unlimited retries. Press **P** to change partners
  and **Enter** to reset. For the parry drill, press **Q** on the gold cue.
- **Sandbox** lets you explore and test spells. Try bringing down the
  bridge in the Vault or breaching the keep in Castle Grounds.
- **Survival**, **Battle Royale** and **Capture the Flag** also use all
  four maps. The other modes choose their own layouts.

Move with **WASD** and aim with the mouse. Left click casts or charges,
right click uses the alternate cast and **1–0** or the wheel switches
slots. With a sword, hold the left button, drag and release to cut.
Press **Q** to guard, **F** to dash, **Space** to jump and **C** to change
the camera. Hold **Tab** for help. **Esc** releases the pointer. The match
menu pauses play and lets you return to mode selection.

On touch screens, play in landscape. Drag on the left to move, swipe on
the right to aim and tap the spell bar to change slots.

## How it runs

The [solo adapter](web/solo.flex) advances WizardWars' existing desktop
simulation at 60 ticks per second in the browser. The [browser patch](web/browser.patch)
connects the original menu, controls and WebGL renderer to that simulation,
accepts the launcher's numeric arena IDs and loads resources relative to
the game directory. The launcher publishes the client files listed by
the upstream build. Nothing needs to be installed by players.

Private multiplayer rooms require a separate WebSocket host. For those,
follow the [upstream room service guide](https://github.com/puppycorp/wizardwars#run-a-private-room-service).

## Build and update

Follow the [launcher instructions](../launcher/README.md#build-and-test)
for dependencies. To build just WizardWars from this directory, run

```sh
mkdir -p build
export FLEXSCRIPT_LIB="$(flexscript --print-sdk)"
flexscript build.flex -o build/make
build/make web-test
bunx serve build/web
```

Open the printed address. Append `?arena=3` to preselect Castle Grounds or
`?arena=vault&mode=practice&partner=parry&play=1` to start a drill.

[build.flex](build.flex) fetches [the game revision](wizardwars.lock)
and the [shared SDK](../launcher/flexscript.lock) into local build caches.
It stages the patch in a temporary copy and invokes the game's existing
asset baker and web packager. Both source checkouts stay clean. The
[cover and arena previews](assets/) are WebP captures of the game's
WebGL renderer.

To update, put the new full public commit ID in `wizardwars.lock`, check
the browser patch against that revision and rerun the launcher tests.
