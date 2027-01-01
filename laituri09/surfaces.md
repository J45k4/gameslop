# Kenttien materiaalit

Pelin mukana toimitettavat kuvat ja valaistus perustuvat seuraaviin
[Poly Havenin CC0-aineistoihin](https://polyhaven.com/license).

| Lähde | Tekijä | Käyttö |
| --- | --- | --- |
| [Concrete Floor Damaged 01](https://polyhaven.com/a/concrete_floor_damaged_01) | Rob Tuytel | Lattiapinnat ja niiden kulumat |
| [Metal Plate 02](https://polyhaven.com/a/metal_plate_02) | Rob Tuytel | Maalipinnan alta erottuva teräs ja naarmut |
| [Wood Planks](https://polyhaven.com/a/wood_planks) | Amal Kumar | Sataman rahtilaatikot |
| [Kloppenheim 03 (Pure Sky)](https://polyhaven.com/a/kloppenheim_03_puresky) | Greg Zaal ja Jarod Guest | Sataman ja Kasvihuoneen taivas ja heijastukset |

`surface-data.flex` sisältää pakatut materiaalit. Peli ei tarvitse
verkkoyhteyttä eikä erillistä kuvakansiota.

## Materiaalien päivittäminen

1. Tallenna kunkin pintamateriaalin 1K JPG -tiedostot (diff, nor_gl, arm)
   alkuperäisillä tiedostonimillä kansioon `build/tex/`. Tallenna samaan
   kansioon taivaan 1K HDR -tiedosto `kloppenheim_03_puresky_1k.hdr`.
2. Käännä `tools/pack-surfaces.flex` projektin Flexscriptillä ja suorita
   ohjelma `build/`-kansiossa. Se kirjoittaa tiedoston `../surface-data.flex`.
3. Käännä peli uudelleen. Tarkista valon suunta, kiilto ja värit
   sekä nopeus- että laatutilassa.
