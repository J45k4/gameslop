# Setaworld

[**Play Setaworld**](https://j45k4.github.io/gameslop/setaworld/) · [Slop Launcher](https://j45k4.github.io/gameslop/) · [Concept art](design/README.md)

[![The Solstice GT on Palm Strand, with the SOL hotel across the street](assets/cover.webp)](https://j45k4.github.io/gameslop/setaworld/)

Press **Enter** to start in Port Seta. The orange Solstice GT is parked
beside you. Press **E**, hold **W** and drive north toward the SOL sign.
Slow down at the first intersection to turn left into town. To get out,
hold **Space** until the car stops and press **E** again.

There is no required route. Walk the waterfront, take a sedan or a 4×4,
head across either bridge to Breakwater, or open **F** to pick a job.
This is a single-player game. A hardware-accelerated browser gives the
best view of the city.

## Jobs

Select a row with the arrow keys and press **Enter**, or click the row.
The gold marker shows the next objective. You can replay any job. Press
**F** then **X** to return to free roam.

| Job | What to do | Pay |
| --- | --- | ---: |
| Coast Run | Cross the start line beside the hotel, then drive through all eight gates in under 1 minute 50 seconds. Brake before a turn and tap the handbrake to swing the rear around. | $600 |
| Special Delivery | Collect the parcel in South Marina, cross the south bridge, deliver it in Breakwater and return over the north bridge to West End. | $850 |
| Customs Raid | Cross to the freight yard, take out five dock guards, then get out and walk up to the case near shed 07. Cars and walls provide cover. | $1,200 |
| Straight Shot | Walk to the marked spot on Palm Strand. Face the water and hit the six orange targets. Use the first-person view for a clearer shot. | $350 |

**M** opens a north-up map. White dots mark available cars, red dots mark
hostiles and green crosses mark service stations. In free roam, click on
land to set a waypoint. Right-click on the map to clear it.

Stealing an occupied car or firing in town can bring the patrol. Get away
until the pursuit timer expires. Driving into a service station restores
health, ammunition and the car's condition for free. While stopped there,
press **G** for a $100 respray to lose the patrol.

The browser keeps your cash, completed jobs, best lap and sound setting
when local storage is available. Reloading starts a fresh city. Getting
knocked out costs up to $150. You can also choose **Return to Palm Strand**
from the pause menu if you get stuck. This ends the current job.

## Controls

| Action | Keyboard or mouse |
| --- | --- |
| Walk, steer, accelerate or reverse | **W A S D** |
| Sprint | **Shift** |
| Jump or handbrake | **Space** |
| Enter or exit a stationary car | **E** |
| Look around on foot | Mouse or arrow keys |
| Aim and fire | Hold the right mouse button to zoom. Left-click or press **J** to fire. |
| Sidearm or Vector SMG | **1** or **2**, or **Q** to switch |
| Reload | **R** |
| Switch camera on foot or in a car | **C** |
| Horn or patrol siren | **H** |
| Respray at a service station | **G** |
| Map or jobs | **M** or **F** |
| Sound | **V** |
| Pause and controls | **Esc** or **P** |
| Resume, return to Palm Strand or leave for the launcher | **Enter**, **Backspace** or **L** in the pause menu |

Click inside the game to capture the mouse. If your browser blocks mouse
capture, drag to look around or use the arrow keys on foot. Leaving the
tab pauses the game.

**Touch controls** work best in landscape. Use the stick on the left to
walk or steer. Push it farther to run. Drag on the right to look, tap
**Aim** to toggle zoom and hold **Fire** while dragging to track a target.
Tap **Drive** beside a car, then hold **Gas** while steering with your
other thumb. Tap the mini-map to set a waypoint and tap the marker again
to remove it. The job name opens the list of jobs.

## Build and play offline

Use the Linux tools in the [launcher build guide](../launcher/README.md#build-and-test).
Run these commands from the Gameslop root. The host driver checks out the
[locked Flexscript revision](flexscript.lock) under `setaworld/build/`,
bootstraps its compiler and uses that revision's engine and Wasm runtime.

```sh
cd setaworld
mkdir -p build
export FLEXSCRIPT_LIB="$(flexscript --print-sdk)"
flexscript build.flex -o build/make
build/make web-test
build/make offline
```

Open `build/Setaworld.html` directly for a self-contained offline copy.
The smaller `build/make web` build writes `build/web/` for the launcher
or any static HTTP server. The game has no server dependency.

## Development and testing

[main.flex](main.flex) enters a retained Flexscript engine scene with
`ENGINE_AUTO`. The simulation runs in 10 ms steps. Positions use millimetres,
headings use thousandths of a degree and north is negative Z. The game
selects a lower detail level on slower devices. On systems with only
emulated GPU adapters, the browser build uses a low-resolution software
renderer. The [browser adapter](web/index.html) handles canvas drawing,
device input, storage, audio output and loading the engine and images.

[Gameplay tests](tests/game.flex) run the Wasm simulation, including a
[driver](tests/jobs.flex) that uses steering, throttle and braking to race
and complete the delivery with traffic active. Tests also cover combat,
the shooting range, camera collisions, recovery, touch input and saves.

To exercise the catalog and the public controls in Chromium, build the
[full site](../launcher/README.md#build-and-test) first. Then run the
following from the Gameslop root.

```sh
export FLEXSCRIPT_LIB="$PWD/setaworld/build/flexscript-$(cat setaworld/flexscript.lock)"
setaworld/build/flex setaworld/tests/browser.flex -o setaworld/build/test-browser
setaworld/build/test-browser chromium launcher/build/site/index.html
```

The [browser test](tests/browser.flex) also accepts the deployed catalog
URL in place of the local path. See [asset sources](ASSETS.md) for the
material pipeline and the in-engine cover camera.
