# Setaworld materials and credits

The [concept sheets](design/README.md) and the original texture atlases
were created with ImageGen for Setaworld. The two general facade atlases
are `blocks.webp` and `shops.webp`. The [building](design/buildings.png)
and [character](design/characters.png) references guided separate surface
atlases for `landmarks.webp`, `heads.webp` and `outfits.webp`. The big
reference sheets live outside the web build.
The WebP images in `design/` are in-engine captures. The cast and vehicle
lineups use fixed camera positions and poses. To encode a capture at its
original resolution, run `build/materials --still frame.png output.webp`.

The following source photographs and environment maps are from
[Poly Haven under CC0](https://polyhaven.com/license).

| Source | Game textures | Use |
| --- | --- | --- |
| [Asphalt 02](https://polyhaven.com/a/asphalt_02) | `road.webp`, `aggregate.webp` | Road colour and OpenGL normal map |
| [Floor Pavement](https://polyhaven.com/a/floor_pavement) | `slabs.webp`, `grout.webp` | Sidewalk colour and OpenGL normal map |
| [Leafy Grass](https://polyhaven.com/a/leafy_grass) | `grass.webp` | Park grass |
| [Seaside Rock](https://polyhaven.com/a/seaside_rock) | `rock.webp` | Coastal terrain |
| [Kloofendal 48d Partly Cloudy Pure Sky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) | `sky.webp`, `clouds.webp` | Lighting, reflections and visible sky |

The city, cars, people, equipment, surface details and [sound effects](audio.flex)
are built in Flexscript. The [wordmark](assets/title.svg) is a vector drawing.
The catalog cover is a frame from the game engine.

## Preparing assets

The game uses the checked-in WebP textures. A regular build needs no
artwork downloads or generation tools. To replace texture sources, see
the input names in [tools/materials.flex](tools/materials.flex). The tool
looks for source files in the local `build/source/` directory. It packs
the lighting probe from a 1K HDR sky and the cloud layer from a 2K version.
Use `build/materials --design` to repack just the landmark and character
atlases from the three corresponding texture PNGs.

To recapture the banner, run the following in `setaworld/` after the
[first build](README.md#build-and-play-offline).

```sh
build/make cover
FLEXSCRIPT_LIB="$PWD/build/flexscript-$(cat flexscript.lock)" \
  build/flex tools/materials.flex -o build/materials
```

Open `build/cover/index.html` through a static server with hardware
acceleration. Capture the full 2079 × 756 viewport at device scale 1 after
the city appears. Save that frame as `build/cover.png`. Run
`build/materials build/cover.png` to write `assets/cover.webp`, then
rebuild the catalog. The [camera](tools/cover.flex) leaves space on the
left for the launcher's live title and buttons.
