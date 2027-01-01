# Laituri 09

**[Open Slop Launcher](https://j45k4.github.io/gameslop/)** · [Play solo](https://j45k4.github.io/gameslop/laituri09/) · [Play together](https://j45k4.github.io/gameslop/laituri09/?multiplayer=1) · [Download for desktop](https://github.com/J45k4/gameslop/releases/latest)

Laituri 09 is a first-person game built with the
[Flexscript engine](https://github.com/J45k4/flexscript/tree/master/libs/engine).
The game generates five arenas, a shooting range, characters and weapons
in code. The Flexscript mixer runs at 48 kHz on desktop and 22.05 kHz in
the browser. Original effects made with Sound are embedded in `shots.flex`
and `foley.flex`.
Use **Enter** for solo play, **K** to cycle maps, **T** to switch sides and
**N** to open multiplayer. The in-game menus and player guide are in Finnish.
See [Build from source](#build-from-source) for Windows, Linux and macOS.

## Pelaaminen

[Pelaa selaimessa](https://j45k4.github.io/gameslop/laituri09/) näppäimistöllä
ja hiirellä tai kosketusnäytöllä. Käännä puhelin vaakatasoon, liiku vasemman
reunan ohjaimella ja katsele ympärillesi pyyhkäisemällä. Ammu pitämällä
**Ammu** pohjassa. Vaihda asetta napauttamalla ammuslaskuria.
Selainversiossa voit pelata kaikkia kuutta yksinpelimuotoa ja
[moninpeliä](https://j45k4.github.io/gameslop/laituri09/?multiplayer=1).
Palaa päävalikosta pelikirjastoon painamalla **Esc**.

Harjoittele botteja vastaan tai pelaa kavereiden kanssa suoran verkkoyhteyden
kautta. Valitse kenttä hiirellä tai **K**-näppäimellä. Vartijat, DM, Pommi ja
Panttivangit pelataan Satamassa, Valimossa tai Kasvihuoneessa. Aim-kentät ovat
Halli ja Tutka. Molemmissa kaksintaistelijat aloittavat laatikoiden takana.

Oikeassa yläkulmassa näkyy enintään neljä viimeisintä pudotusta, uusin
ylimpänä. Rivillä näkyvät ampuja, ase ja pudotettu pelaaja. Kultainen
tähtäin aseen vieressä tarkoittaa pääosumaa. Oma pudotuksesi on merkitty
turkoosilla viivalla vasemmalla ja kuolemasi punaisella viivalla oikealla.
Rivi poistuu viiden sekunnin kuluttua tai erän vaihtuessa.

[Käännä peli lähdekoodista](#build-from-source). Käynnistä Linuxissa ja
Macissa `build/laituri09` ja Windowsissa `build\laituri09.exe`. Pidä
Windowsissa `SDL2.dll` ja `SDL2_ttf.dll` samassa kansiossa pelin kanssa.

## Yksinpeli

Valitse päävalikosta pelimuoto ja ase. Aloita painamalla **Enter**.
Kaikki kuusi pelimuotoa toimivat ilman verkkoyhteyttä.

| Pelimuoto | Tavoite |
| --- | --- |
| Vartijat | Pudota yksin viisi vartijaa 100 sekunnissa. Kolme erävoittoa ratkaisee ottelun. |
| DM | Sinä ja viisi bottia pelaatte kaikki kaikkia vastaan. |
| Pommi | Punainen asentaa pommin, sininen puolustaa ja purkaa. |
| Panttivangit | Sininen saattaa panttivangit turvaan, punainen estää pelastuksen. |
| Aim 1v1 | Kohtaat yhden botin Hallissa tai Tutkassa. |
| Harjoitus | Harjoittele sarjatulen hallintaa ampumaradalla ilman botteja tai aikarajaa. |

Vaihda pelimuotoa nuolilla **← →** ja vaikeustasoa nuolilla **↑ ↓** tai
napsauta haluamaasi vaihtoehtoa. Pommi- ja panttivankipeleissä voit valita
joukkueen hiirellä tai **T**-näppäimellä. Säädä kummankin joukkueen bottimäärä
erikseen **−**- ja **+**-painikkeilla. Omalle puolelle saa 0–2 bottia ja
vastapuolelle 1–3. Botit myös asentavat ja purkavat
pommin ja saattavat panttivankeja turvaan. Pidä itse **E** pohjassa
kohteen vieressä. **Tab** näyttää tulostaulun.

Valitse **Helppo**, **Normaali** tai **Vaikea**. Vaikealla tasolla botit
reagoivat nopeammin, vaihtavat liikesuuntaa useammin ja ampuvat tarkempia
sarjoja. Boteilla on kaikilla tasoilla 100 terveyspistettä.

### Ampumarata

Valitse **Harjoitus** ja paina **Enter**. Taulut ovat aloituspaikasta
katsottuna vasemmalta oikealle 5, 10 ja 15 metrin päässä. Tähtäät aluksi
keskimmäiseen. Kokeile ensin sarjaa liikuttamatta hiirtä. Vedä seuraavassa
sarjassa hiirtä alas ja vertaa osumien hajontaa.

**E** tyhjentää taulut ja nollaa laskurit. **R** vaihtaa lippaan.
Varalippaita riittää, ja osumat säilyvät latauksen ja aseenvaihdon yli.
Tauluissa näkyvät 512 viimeisintä osumaa. Vasemmassa yläkulmassa näet
osumat, laukausten määrän, napakympit ja osumatarkkuuden. Punaiseen
keskiympyrään osunut laukaus on napakymppi.

## Pelaaminen kavereiden kanssa

Käyttäkää samaa peliversiota. Yksi pelaajista toimii isäntänä.

### Selainversio

Valitse pelikirjastossa **Multiplayer** tai paina päävalikossa **N**.
Selainpelaajat pelaavat keskenään WebRTC-yhteydellä. Pelissä voi olla
2–6 pelaajaa, kaksintaistelussa kaksi ja yhteispelissä enintään kolme
kaveria samalla puolella. Ampumarata on yksinpeliä varten.

1. Isäntä valitsee **Host a game**, kirjoittaa nimensä ja valitsee kentän
   ja pelimuodon. Valitse **Team up against bots**, jos pelaatte samalla puolella.
2. Isäntä painaa **Create invite**, kopioi linkin ja lähettää sen yhdelle kaverille.
3. Kaveri avaa linkin, kirjoittaa nimensä ja painaa **Create reply**.
   Hän kopioi vastauskoodin painamalla **Copy reply** ja lähettää sen isännälle.
4. Isäntä liittää koodin kenttään **Reply code** ja painaa **Connect**.
   Tee jokaiselle seuraavalle pelaajalle uusi kutsu.
5. Isäntä painaa **Start match** ja muut **Enter match**.
   Ottelu jatkuu valikossa. Isännän poistuminen sulkee pelin kaikilta.

**Kaverin kutsuminen kesken ottelun** onnistuu DM-pelissä ja yhteispelissä
botteja vastaan, jos tilaa on. Avaa isäntänä pelivalikko painamalla **Esc**
tai napauttamalla taukopainiketta. Valitse **Kutsu pelaaja** tai paina **N**
ja lähetä linkki kaverille. Voit jatkaa peliä painamalla **Back to match**.
Kun saat vastauksen, avaa pelivalikko ja valitse **Näytä kutsu** (**N**).
Liitä vastauskoodi ja paina **Connect**. Kaveri liittyy painamalla
**Enter match**. Pisteet säilyvät ja ottelukello käy koko ajan.

Pidä välilehti auki. Jaa kutsu ja vastaus yksityisesti, sillä ne voivat
sisältää IP-osoitteesi. Peli käyttää oletuksena Googlen STUN-palvelua
yhteyden muodostamiseen. Samassa lähiverkossa voitte valita **Skip STUN
for local play**. Kaikki verkot eivät salli suoraa yhteyttä, eikä pelillä
ole TURN-välityspalvelinta.

### Työpöytäversio

1. Isäntä painaa päävalikossa **N** ja valitsee **Luo peli**. Valitse pelimuoto, kenttä
   ja oikealta **Yhdessä botteja vastaan** tai **Pelaajat**. Valitse yhteispelissä
   myös joukkue, bottimäärät ja vaikeustaso. Paina **Avaa aula**. Jätä koodi tyhjäksi,
   jos haluat pelin arpovan sen.
2. Isäntä kopioi kutsun aulassa painamalla **Ctrl+C** ja lähettää sen kavereille.
   Kutsussa on IPv4-osoite, portti ja kuusinumeroinen koodi, esimerkiksi
   `192.168.1.25:27019 123456`.
3. Muut pelaajat painavat **N**, valitsevat **Liity peliin**, liittävät kutsun
   osoitekenttään painamalla **Ctrl+V** ja painavat Enter.
4. Isäntä aloittaa ottelun painamalla **Enter**. Isännän poistuminen sulkee
   pelin kaikilta.

### Yhdessä botteja vastaan

Joukkueeseen mahtuu isäntä ja kaksi kaveria. Isäntä valitsee omalle puolelle
0–2 bottia ja vastapuolelle 1–3. Pelin voi aloittaa yksinkin. Kaikkiin neljään
pelimuotoon voi liittyä kesken ottelun. Kaveri saa ensin vapaan paikan.
Jos joukkue on täynnä, hän jatkaa botin paikalla samoilla terveyspisteillä,
ammuksilla ja tuloksella. Kaverin lähtiessä peli palauttaa botteja enintään
isännän valitseman määrän.

- **Tiimi-DM**. Ensimmäisenä kymmenen
  pudotusta kerännyt joukkue voittaa. Viiden minuutin kohdalla suurempi
  pistemäärä ratkaisee. Palaat peliin kolmen sekunnin kuluttua pudotuksesta.
- **Pommi** ja **Panttivangit**. Joukkueen valinta määrää tehtävän.
  Alla on molempien puolten ohjeet.
- **Aim** pelataan Hallissa tai Tutkassa. Pudottakaa koko
  vastustajajoukkue. Ensimmäinen kolme erää voittanut joukkue voittaa.

**Pelaajat**-valinnalla pelaatte keskenänne. Joukkueet jaetaan
automaattisesti ja isäntä aloittaa punaisessa joukkueessa. Tällöin vain
DM-peliin voi liittyä kesken ottelun.

### Yhteys

Kutsu ehdottaa isännän lähiverkon osoitetta. Samassa lähiverkossa se toimii,
kun isännän palomuuri sallii yhteyden pelin TCP-porttiin (oletus 27019).
Jos koneella on useita verkkosovittimia, tarkista osoite. Eri verkoista
pelatessa voitte käyttää yhteistä VPN-verkkoa ja vaihtaa kutsuun isännän
VPN-osoitteen. Suora internetyhteys vaatii tavoitettavan IPv4-osoitteen
ja reitittimestä riippuen porttiohjauksen.

Peli ei muuta palomuurin tai reitittimen asetuksia eikä käytä välityspalvelinta.
Yhteys on salaamaton. Pelikoodi rajaa liittymistä, joten jaa se vain kavereille.
Suosi luotettua lähiverkkoa tai VPN-verkkoa.

## Pelimuotojen säännöt

| Pelimuoto | Pelaajia keskenään | Tavoite |
| --- | --- | --- |
| DM | 2–6 | Kaikki kaikkia vastaan. Kymmenen pudotusta tai korkein pistemäärä viiden minuutin kohdalla voittaa. Palaat peliin kolmen sekunnin kuluttua pudotuksesta. |
| Pommi | 2–6 | Punainen pitää E:tä pohjassa A- tai B-alueella 2,5 sekuntia. Sininen voi purkaa pommin pitämällä E:tä pohjassa neljä sekuntia ennen 35 sekunnin ajastimen päättymistä. |
| Panttivangit | 2–6 | Sininen ottaa kaksi robottia mukaansa pitämällä E:tä pohjassa kummankin vieressä ja saattaa ne pelastusalueelle. Punainen puolustaa. |
| Aim 1v1 | 2 | Pudota vastustaja ennen ajan loppumista. |

Pommi-, panttivanki- ja Aim-otteluissa ensimmäinen kolme erää voittanut
joukkue voittaa. Erä kestää 100 sekuntia. Asennettu pommi pitää erän
käynnissä, kunnes se puretaan, ajastin päättyy tai kaikki puolustajat putoavat.
Joukkuetoverit eivät vahingoita toisiaan.

Kun kuolet, kamera laskeutuu hahmon mukana maahan. Jos erä jatkuu ilman
uudelleensyntymistä, siirryt noin sekunnin kuluttua seuraamaan elossa
olevaa joukkuetoveria. **Hiiren vasen painike** vaihtaa seurattavaa.
Seuraavan erän alussa näkymä palaa omaan hahmoosi.

## Ohjaus

| Näppäin | Toiminto |
| --- | --- |
| Enter | Aloita, jatka tai siirry seuraavaan erään |
| WASD ja hiiri | Liiku ja katso ympärillesi |
| Vasen hiiren painike | Ammu tai pidä pohjassa sarjatulta varten |
| Oikea hiiren painike | Tähtää pitämällä painike pohjassa. Kohde näkyy noin 1,7-kertaisena. |
| 1 tai 2 | Valitse AK-47 tai M4 |
| Hiiren rulla tai Q | Vaihda asetta |
| R | Lataa |
| Välilyönti | Hyppää. Pidä pohjassa ketjuttaaksesi hypyt. |
| Shift | Kävele hitaasti ilman askelääniä |
| Ctrl tai C | Kyykisty |
| E pohjassa | Asenna, pura tai ota panttivanki mukaan |
| E ampumaradalla | Tyhjennä taulut ja nollaa laskurit |
| Tab pohjassa | Näytä tulostaulu DM-, Pommi-, Panttivangit- ja Aim-peleissä |
| N | Avaa moninpeli päävalikosta |
| F2 | Avaa työpöytäversion grafiikka-asetukset päävalikosta tai pelin aikana |
| F3 | Näytä tai piilota nopeus ja FPS |
| F4 | Vaihda kuvatilaa pelin aikana tai valikossa |
| M | Äänet päälle tai pois |
| F11 | Vaihda koko näytön tilaan tai takaisin |
| Esc | Avaa valikko ja vapauta hiiri. Yksinpeli pysähtyy, verkko-ottelu jatkuu. Päävalikossa Esc sulkee pelin. |
| Askelpalautin | Palaa yksinpelin tauko- tai tulosruudusta päävalikkoon |

**Bunnyhop.** Ota vauhtia W:llä ja pidä välilyönti pohjassa. Vapauta W
ilmassa. Paina D:tä ja käännä hiirtä loivasti oikealle, sitten paina
A:ta ja käännä vasemmalle. Vaihda puolta sulavasti. Voit myös ajoittaa
hypyt itse painamalla välilyöntiä juuri ennen laskeutumista.

Alareunan mittari näyttää vaakanopeuden ja FPS-lukeman. Nopeus muuttuu
kultaiseksi, kun ylität tavallisen 5 m/s juoksuvauhdin. Hyppimällä voit
päästä 7,5 m/s asti. Maassa pysähdyt nopeammin napauttamalla vastakkaista
liikenäppäintä. Esimerkiksi oikealle liikkuessa vapauta D ja napauta A:ta.

Stereoäänellä kuulet, mistä suunnasta vihollinen lähestyy. Askeleet ja
hyppyjen alastulot vaimenevat etäisyyden kasvaessa ja esteiden takana.
Kyykyssä tai **Shift** pohjassa voit liikkua äänettömästi.

Tutkassa näkyvät suojat, oma katselusuunta sekä hetkittäin ampuvat
vastustajat. AK-47 tekee enemmän vahinkoa osumaa kohti. M4 ampuu
nopeammin ja tähtäin nousee vähemmän. Molemmilla on omat lippaat ja
varapatruunat. Aseen vaihto keskeyttää latauksen. Laukausvana näyttää luodin
reitin ensimmäiseen osumaan asti. Myös muiden pelaajien ja bottien laukaukset
näkyvät.

## Grafiikka

Kenttien [pintamateriaalit ja taivas](surfaces.md) ovat mukana pelissä.
Kulumajäljet sekä puun ja metallin kiilto näkyvät molemmissa kuvatiloissa.

Selaimessa voit vaihtaa kuvatilaa painamalla **F4**.
Työpöytäversiossa avaa **Grafiikka** päävalikosta tai taukovalikosta tai paina **F2**.
Napsauta vaihtoehtoa tai valitse rivi nuolilla **↑ ↓** ja arvo nuolilla
**← →**. Muutos näkyy heti kentässä ja tallentuu automaattisesti.
**R** palauttaa oletukset ja **Esc** palaa edelliseen valikkoon.
Verkko-ottelu jatkuu asetusten ollessa auki.

| Asetus | Vaikutus |
| --- | --- |
| Kuvatila | **Nopeus** on oletus. **Laatu** lisää jälkikäsittelyn ja epäsuoran valon varjostuksen. |
| 3D-tarkkuus | 540p, 720p, 900p tai 1080p määrää 3D-kuvan pikselimäärän ylärajan. Oletus on 720p. Yläkulmassa näkyy todellinen tarkkuus. Kuvasuhde seuraa ikkunaa ja käyttöliittymä piirretään erikseen. |
| Varjot | Valitse varjokartan sivun pituudeksi 512, 1024 tai 2048 pikseliä tai kytke varjot pois. Oletus on 2048. |
| Kirkkaus | Säädä pelimaailman valotusta välillä 75–150 %. |
| FPS-raja | Valitse 60, 120, 144, 165 tai 240 FPS tai **Vapaa**. Oletus on 165 FPS. |
| Näyttötila | Vaihda ikkunan ja koko näytön välillä. |
| Mittarit | Näytä tai piilota nopeus ja FPS. |

Jos haluat lisää nopeutta Laatu-tilassa, kokeile ensin 1024 pikselin
varjokarttaa ja tarvittaessa 540p-tarkkuutta. Ohjelmistorenderöinti säätää
tarkkuutta automaattisesti. Macin Metal-versiossa tarkkuus on 1280 × 720
ja kuvatila määrää varjokartan koon.

## Build from source

Start on Linux x86-64 or in WSL with Git and an
[installed Flexscript compiler and SDK](https://github.com/J45k4/flexscript/blob/master/docs/upgrade.md#installing-040).
To play on Linux, install SDL2 (2.26+), SDL2_ttf (2.0.18+), FreeType,
Fontconfig and a sans-serif font. An OpenGL 4.5 driver with EGL is
recommended. The engine can also render in software.

```sh
git clone https://github.com/J45k4/gameslop.git
cd gameslop/laituri09
mkdir -p build
FLEXSCRIPT_LIB="$(flexscript --print-sdk)" flexscript build.flex -o build/make
build/make run
```

Run the remaining commands from `laituri09/`. The first build fetches
the [locked SDK revision](flexscript.lock) into `flexscript/` and compiles
its desktop compiler into `build/flex`. This revision includes the Windows
and macOS targets, the [retained renderer updates](https://github.com/J45k4/flexscript/pull/6)
and [WebRTC data channels](https://github.com/J45k4/flexscript/pull/7).
You can rebuild offline with `build/make` and start
`build/laituri09` directly. If you change the lock, move your existing
`flexscript/` aside before rebuilding. To try a different development SDK
without touching the pin, use its matching compiler and libraries together.

```sh
FLEXSCRIPT_LIB=/path/to/flexscript/libs /path/to/flexscript/build/stage2 main.flex -o build/laituri09
```

### Browser

Follow the [Slop Launcher build instructions](../launcher/README.md) to
build the complete Pages site. From this game folder, `build/make web`
compiles the game and copies the locked SDK's canvas adapter to `build/web/`.
The web build requires GNU patch. Use `build/make web-test` to run the
browser simulation and WebRTC protocol tests with Bun. To test the packaged
page with two real browser peers, run the following in this game directory.

```sh
build/flex tests/browser.flex -o build/browser-test
build/browser-test chromium build/web/index.html
```

The SDK provides `import "webrtc";` and the browser device in
`libs/webrtc/web.js`. The game owns invitations, seats and the authoritative
match. Desktop TCP and WebRTC exchange the same input and snapshot records.
The browser test exchanges complete descriptions locally without a STUN server.

To regenerate the six location images with the native engine, run
`build/make previews` with ImageMagick installed.

### Windows x64

On Linux or in WSL the Windows build applies the
[rendering update](windows-render.patch) to its temporary SDK copy.
Remove the patch and its build step once the pinned SDK includes
[Flexscript PR #8](https://github.com/J45k4/flexscript/pull/8).

```sh
build/make windows
```

The update lets OpenGL render the next frame while SDL presents the
previous one. The game keeps at most one previous copy in flight.
Resolution, shadows and post-processing stay at the selected settings.
With the unpatched SDK the game still builds and waits for each frame.

The build writes `build/laituri09.exe` and the Windows tests. In PowerShell,
from the same game directory, install the SDK's verified SDL runtimes and
start the game.

```powershell
.\flexscript\scripts\install-windows-graphics.ps1
Copy-Item .\flexscript\build\SDL2.dll, .\flexscript\build\SDL2_ttf.dll .\build\
.\build\laituri09.exe
```

### macOS

The locked SDK includes the software rendering improvements and guards
x86 kernel calls on Apple silicon. For a local Apple silicon build, replace
`-O2` below with `-O3 -mcpu=native`.

Run `build/make macos` on Linux or in WSL. Copy the generated `build/*.cpp`
files and `flexscript/platform/macos/runtime.hpp` to an Intel or Apple
silicon Mac, keeping their relative paths. The macOS target uses Apple
Clang and system fonts. On Apple silicon, build the optional Metal adapter
from the game directory before launching. The shader source is embedded in
the library and compiled by Metal at startup.

```sh
mkdir -p build/Frameworks
clang++ -std=c++17 -arch arm64 -O3 -fobjc-arc -dynamiclib \
  -framework Foundation -framework Metal \
  -Wl,-sectcreate,__TEXT,__scene,macos/Scene.metal \
  -install_name @rpath/FlexMetal.dylib macos/FlexMetal.mm \
  -o build/Frameworks/FlexMetal.dylib
```

The Flexscript adapter in `metal.flex` submits retained draw packets to
`macos/FlexMetal.mm`. The bridge uses the packet layout of the locked SDK.
Check the layouts against `libs/engine/schedule.flex` when upgrading.
Metal draws the scene at 1280 × 720 with 4× MSAA where supported. F4
switches the shadow map between 1024 × 1024 in fast mode and 2048 × 2048
in quality mode. SDL composites the HUD. If the library or device
is unavailable the game uses the software renderer. Use `--software` to
select it explicitly on macOS. Compare `--benchmark` and
`--software --benchmark` and check the reported backend. For a local app
bundle put the signed library alongside SDL under `Contents/Frameworks`
with `Contents/MacOS/Frameworks` pointing to `../Frameworks`, then sign
the app again.

Copy `SDL2.framework` and `SDL2_ttf.framework` from the
[SDL2](https://github.com/libsdl-org/SDL/releases/download/release-2.32.10/SDL2-2.32.10.dmg)
and [SDL2_ttf](https://github.com/libsdl-org/SDL_ttf/releases/download/release-2.24.0/SDL2_ttf-2.24.0.dmg)
disk images into `build/Frameworks/` beside the executable. The loader
also checks `/Library/Frameworks` and the default Homebrew library directories.

```sh
clang++ -std=c++17 -iquote flexscript -O2 -fno-fast-math -ffp-contract=off \
  -Wl,-rpath,@executable_path/Frameworks build/laituri09.cpp -o build/laituri09
build/laituri09
```

### Launch options

Interactive play loads graphics preferences from the SDL user preferences
folder (`Gameslop/Laituri09/graphics.bin`). Use `--quality` or `--fast` to
override the saved profile for one launch. Benchmarks and captures ignore
saved settings. Benchmarks default to fast mode and captures to quality mode.

Use `--mute` to disable sound and `--field 0` through `--field 4` to
select Satama, Valimo, Kasvihuone, Halli or Tutka. Use `--training`
or `--field 5` to select the shooting range. Use `--capture` to
save the scene and HUD as a PNG. A capture waits for the stationary
preview to finish refining. The game reports the preview method and
engine backend separately. With the pinned SDK, compatible Linux systems
can use Vulkan ray queries while OpenGL handles display. Windows uses
rasterization. For headless Linux captures, set `SDL_VIDEODRIVER=dummy`.

```sh
build/laituri09 --field 2 --m4 --aim --capture build/kasvihuone.png
build/laituri09 --menu --capture build/menu.png
build/laituri09 --training --quality
build/laituri09 --benchmark --quality
```

## Tarkistukset

Aja Linuxissa `build/make test`. Se tarkistaa ottelut, pelimuodot,
reitinvalinnan, botit ja kentät sekä moninpelin ja kuvakaappaukset.
Verkkotesti käynnistää isännän ja vieraat eri prosesseissa samalla koneella.
Testi käyttää vain osoitetta `127.0.0.1` ja järjestelmän valitsemaa vapaata
porttia. Kuvakoe tarkistaa, että pelistä ja valikosta tallentuu kaksi
erilaista 1280 × 720 pikselin kuvaa.

Windowsissa voit ajaa samat tarkistukset PowerShellissä käännöksen jälkeen.

```powershell
Push-Location build
try {
    foreach ($test in 'match', 'versus', 'navigation', 'bots', 'fields', 'network') {
        & ".\$test.exe"
        if ($LASTEXITCODE) { throw "$test failed" }
    }
    .\laituri09.exe --capture satama.png
    if ($LASTEXITCODE) { throw 'Game capture failed' }
    .\laituri09.exe --menu --capture menu.png
    if ($LASTEXITCODE) { throw 'Menu capture failed' }
    .\capture.exe satama.png menu.png
    if ($LASTEXITCODE) { throw 'Image check failed' }
} finally {
    Pop-Location
}
```

Macissa käännä myös testien `.cpp`-tiedostot samoilla valitsimilla kuin
peli. Käynnistä verkkotesti `build/`-kansiosta komennolla `./network`,
jotta se löytää oman ohjelmatiedostonsa.

## GitHub Releases

The Laituri 09 workflow tests pull requests that touch this game or its
workflow. Run it manually without a version to test packaging without
publishing. The three package artifacts are available on the workflow run.

To publish, change [VERSION](VERSION) to a new `vMAJOR.MINOR.PATCH` and
merge that change into `master`. The workflow builds the merge commit and
creates its tag when publishing. Other changes on master do not publish.

For a release without a VERSION change, open **Actions → Laituri 09 → Run workflow**, select
`master` and enter an unused tag such as `v1.2.3`. Alternatively, push a
new `vMAJOR.MINOR.PATCH` tag on the commit to release. Use one method per
version. After all three platforms pass, the release job creates a GitHub
Release with generated notes, three archives and `SHA256SUMS`. It uses
the built-in GitHub token. Only that job requests repository write access.

- Linux x64 includes the executable and guide. Install the SDL and font
  dependencies listed under Build from source.
- Windows x64 includes the game, SDL runtime DLLs and readme files.
- Apple silicon includes the Metal adapter, SDL frameworks and guide in
  an ad-hoc signed app. It has no Developer ID signature or notarization.
  macOS may block a downloaded copy.

To check the downloads on Linux, put all archives next to `SHA256SUMS`
and run `sha256sum -c SHA256SUMS`. On macOS use `shasum -a 256 -c SHA256SUMS`.
