# The worklist: level 3, Venice 1201-1202

83 drawings in 12 batches. Batches 1-7 are the first priority (what the player sees most), 8-12 the next. Each entry gives the file name to save the drawing under (`<name>.png`), its spec sheet, where it stands, and the image prompt to use. RULES.md holds for every one.

A building's size is its sheet's frame. A prop's and a kit piece's Size is the box the import script fits it into, not its sheet's frame: draw it in that box's proportions. For a prop it is its room (the box its drawing filled in the game before any drawing was delivered, kept in the catalogue), the green box on its sheet.

Not in this kit (later kits): the ground tiles (floors, shores, quays, the lagoon and masonry tiles, the dune grass), the precinct wall's blocks (wallBlock_0 and wallBlock_1: the game draws one on every wall tile, so they must join like tiles), the One-Dog Band's animation frames, the gangplank exits and the six dressed ships of level 4.1. Until a drawing is delivered the game shows a plain block labelled with its name, so any drawing can be skipped.

| batch | what | drawings | deliver as |
|---|---|---|---|
| 1 | the style test: a shed, a house, the basilica | 3 | Venice_Art_01.zip |
| 2 | the Piazza San Marco | 7 | Venice_Art_02.zip |
| 3 | Castello, the Arsenale and the Lido's abbey | 8 | Venice_Art_03.zip |
| 4 | the low buildings placed most, a tall house, the knight's kit | 9 | Venice_Art_04.zip |
| 5 | the ships | 7 | Venice_Art_05.zip |
| 6 | inside San Marco: walls and piers | 7 | Venice_Art_06.zip |
| 7 | inside San Marco: the furnishings, and the lagoon backdrop | 5 | Venice_Art_07.zip |
| 8 | the Venetian houses | 8 | Venice_Art_08.zip |
| 9 | the other low buildings and the barges | 7 | Venice_Art_09.zip |
| 10 | the crusaders' camp on the Lido | 8 | Venice_Art_10.zip |
| 11 | props: the well, the post, the stall, the tents, the far ships | 8 | Venice_Art_11.zip |
| 12 | props: the trees, the vine, the scrub | 6 | Venice_Art_12.zip |

## Batch 1: the style test: a shed, a house, the basilica

3 drawings, first priority. Deliver as **Venice_Art_01.zip**: the PNGs below, each named as given, at the zip's root.

### 1.1  vl1x2b  (house, 1 x 2 tiles)

Save as: **vl1x2b.png** · spec sheet: pages/vl1x2b.png · stands in: venice x17 (the overview's block labelled vl1x2b) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (22 px above the ground), 1 x 2 tiles: a lean-to shed: timber posts, a tiled roof, sacks.
Footprint: 1 x 2 tiles, a diamond 48 x 24 px at 1:1, the lower-left side (WEST, lit) along 1 tile, the lower-right side (SOUTH, shaded) along 2 tiles. Open below: its posts (or columns, or piers) stand on the diamond's four corners (left, front, right and back). Nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the posts' diamond.
Height: posts 14 px + roof 8 px = 22 px above the diamond. The whole drawing at 1:1 is 48 x 46 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 192 x 184.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 1.2  vh2x4a  (house, 2 x 4 tiles)

Save as: **vh2x4a.png** · spec sheet: pages/vh2x4a.png · stands in: venice x7 (the overview's block labelled vh2x4a) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian house of about 1200, 2 x 4 tiles: two storeys of brick with stone sills, a shop on the ground floor with timber shutters, an arched door, a roof of curved tiles (coppi).
Footprint: 2 x 4 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 4 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 36 px (about 2 storeys) + roof 12 px = 48 px above the diamond. The whole drawing at 1:1 is 96 x 96 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 384.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Gothic ogee windows, funnel chimneys and altane (15th-century paintings), uniform tall facades, plaster in modern colours.
```

### 1.3  sanMarco  (landmark, 6 x 6 tiles)

Save as: **sanMarco.png** · spec sheet: pages/sanMarco.png · stands in: venice (the overview's block labelled sanMarco) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: San Marco as the Contarini church dedicated in 1094: a severe BRICK Greek-cross church; five LOW brick domes on short drums (lead sheathing at most; no lanterns); the WEST front (lower-left face, lit) a brick narthex of round arches and deep niches, three portals, little marble, a mosaic lunette over the middle portal at most; the SOUTH flank (lower-right face, shaded) brick with blind arcading, the narthex's south end walled as an entry hall. KNOWN: the plan, the five domes, the narthex; LIKELY: the low brick domes before the 13th-century timber shells; CONJECTURE: the facade's detail.
Footprint: 6 x 6 tiles, a diamond 192 x 96 px at 1:1. The lower-left face (WEST, lit) runs along 6 tiles, the lower-right face (SOUTH, shaded) along 6 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 40 px (about 2 storeys) + roof 48 px = 88 px above the diamond. The whole drawing at 1:1 is 192 x 184 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 768 x 736.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the 13th-century high timber domes with lanterns, the marble skin and two tiers of columns, the four bronze horses (after 1204), the Gothic crown of pinnacles and statues (15th c.), the Tetrarchs and the Pilastri Acritani (spoils of 1204 and 1258).
```

## Batch 2: the Piazza San Marco

7 drawings, first priority. Deliver as **Venice_Art_02.zip**: the PNGs below, each named as given, at the zip's root.

### 2.1  sanMarcoCampanile  (landmark, 2 x 2 tiles)

Save as: **sanMarcoCampanile.png** · spec sheet: pages/sanMarcoCampanile.png · stands in: venice (the overview's block labelled sanMarcoCampanile) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: St Mark's campanile as Vitale II Michiel left it (1156-1172): a plain BRICK square shaft with shallow pilaster strips, a belfry of round arches, a PYRAMIDAL spire; the city's tallest thing and the ships' landmark. It stands at the corner where the Piazza meets the Piazzetta, a low house against its west (lower-left) face (the square's south side built up to it: LIKELY). Height compressed: the real tower is about 12 storeys of a house.
Footprint: 2 x 2 tiles, a diamond 64 x 32 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 160 px (about 9 storeys) + roof 40 px = 200 px above the diamond. The whole drawing at 1:1 is 64 x 232 px, 3.6 times as tall as it is wide: keep exactly that outline; drawn 4x it is 256 x 928.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the gilded angel (1513), the masonry spire of 1512-1514, the Loggetta at its foot (1540s), a free-standing tower in an open square.
```

### 2.2  palazzoDucale  (landmark, 6 x 6 tiles)

Save as: **palazzoDucale.png** · spec sheet: pages/palazzoDucale.png · stands in: venice (the overview's block labelled palazzoDucale) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: Ziani's Doge's palace (rebuilt 1173-1177): Veneto-Byzantine ranges round a court. WEST front (lower-left, lit, on the Piazzetta): a ground-floor portico of round arches and an open loggia above. SOUTH front (lower-right, shaded, on the Molo and the lagoon): a range over a portico with a square corner TOWER at each end of this front (kept from the old castle). Brick and Istrian stone, tiled roofs; the court's arcades glimpsed over the roof line. KNOWN: Ziani's rebuilding; CONJECTURE: every detail of its form.
Footprint: 6 x 6 tiles, a diamond 192 x 96 px at 1:1. The lower-left face (WEST, lit) runs along 6 tiles, the lower-right face (SOUTH, shaded) along 6 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 52 px (about 3 storeys) + roof 20 px = 72 px above the diamond. The whole drawing at 1:1 is 192 x 168 px, 1.1 times as wide as it is tall: keep exactly that outline; drawn 4x it is 768 x 672.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the pink Gothic palace of 1340 onward, the Porta della Carta (1438), the Bridge of Sighs (1600), the Scala dei Giganti.
```

### 2.3  procuratia  (landmark, 4 x 4 tiles)

Save as: **procuratia.png** · spec sheet: pages/procuratia.png · stands in: venice x3 (the overview's block labelled procuratia) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a segment of Ziani's long building on the north side of the Piazza (the later Procuratie Vecchie's ancestor): two storeys, a continuous ground-floor arcade of Veneto-Byzantine stilted round arches with shops, dwellings above with paired arched windows, tiled roof. The arcade is on the SOUTH face (lower-right, shaded) toward the square; the lower-left face is a plain party wall (the next segment stands against it).
Footprint: 4 x 4 tiles, a diamond 128 x 64 px at 1:1. The lower-left face (WEST, lit) runs along 4 tiles, the lower-right face (SOUTH, shaded) along 4 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 36 px (about 2 storeys) + roof 12 px = 48 px above the diamond. The whole drawing at 1:1 is 128 x 112 px, 1.1 times as wide as it is tall: keep exactly that outline; drawn 4x it is 512 x 448.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the Procuratie Vecchie of 1512 (three storeys, 50 arches), the clock tower (1496-99), cafe arcades.
```

### 2.4  procuratiaEnd  (landmark, 4 x 4 tiles)

Save as: **procuratiaEnd.png** · spec sheet: pages/procuratiaEnd.png · stands in: venice (the overview's block labelled procuratiaEnd) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the west end of Ziani's long building on the north side of the Piazza (the later Procuratie Vecchie's ancestor): two storeys, a continuous ground-floor arcade of Veneto-Byzantine stilted round arches with shops, dwellings above with paired arched windows, tiled roof. The arcade is on the SOUTH face (lower-right, shaded) toward the square; the lower-left (west) face is a finished gable with a corner pier and one arched door.
Footprint: 4 x 4 tiles, a diamond 128 x 64 px at 1:1. The lower-left face (WEST, lit) runs along 4 tiles, the lower-right face (SOUTH, shaded) along 4 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 36 px (about 2 storeys) + roof 12 px = 48 px above the diamond. The whole drawing at 1:1 is 128 x 112 px, 1.1 times as wide as it is tall: keep exactly that outline; drawn 4x it is 512 x 448.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the Procuratie Vecchie of 1512 (three storeys, 50 arches), the clock tower (1496-99), cafe arcades.
```

### 2.5  sanGeminiano  (landmark, 4 x 3 tiles)

Save as: **sanGeminiano.png** · spec sheet: pages/sanGeminiano.png · stands in: venice (the overview's block labelled sanGeminiano) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: San Geminiano, the small church Ziani rebuilt at the Piazza's west end, drawn BROAD to fit its footprint (ADAPTATION: its true plan is not known): brick, one straight tiled roof whose ridge runs east from the middle of its WEST end (lower-left, lit, the long face here: a broad gable end), a semicircular brick apse standing out from the middle of that west wall under its own half-cone tiled roof; its SOUTH flank (lower-right, shaded, the short face) with one arched side portal and two small round-arched windows; a low bell-gable on the ridge's east end; its east front faces the square and is not seen from this side.
Footprint: 4 x 3 tiles, a diamond 112 x 56 px at 1:1. The lower-left face (WEST, lit) runs along 4 tiles, the lower-right face (SOUTH, shaded) along 3 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 28 px (about 1.5 storeys) + roof 12 px = 40 px above the diamond. The whole drawing at 1:1 is 112 x 96 px, 1.2 times as wide as it is tall: keep exactly that outline; drawn 4x it is 448 x 384.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Sansovino's church of 1557, the Ala Napoleonica (1807).
```

### 2.6  ospizioOrseolo  (landmark, 5 x 3 tiles)

Save as: **ospizioOrseolo.png** · spec sheet: pages/ospizioOrseolo.png · stands in: venice x2 (the overview's block labelled ospizioOrseolo) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the Orseolo pilgrims' hospice and its row on the Piazza's south side: LOW: one storey and a loft, brick, a timber gallery and shop shutters on the SOUTH face (lower-right) toward the Molo, tiled roof. KNOWN: the hospice stood on the square's south side by the campanile; LIKELY: the line of its front (the square's 1202 south edge); CONJECTURE: its form.
Footprint: 5 x 3 tiles, a diamond 128 x 64 px at 1:1. The lower-left face (WEST, lit) runs along 5 tiles, the lower-right face (SOUTH, shaded) along 3 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 10 px = 24 px above the diamond. The whole drawing at 1:1 is 128 x 88 px, 1.5 times as wide as it is tall: keep exactly that outline; drawn 4x it is 512 x 352.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the Procuratie Nuove (from 1581), the Library (1537).
```

### 2.7  sanMarcoCanonica  (landmark, 6 x 3 tiles)

Save as: **sanMarcoCanonica.png** · spec sheet: pages/sanMarcoCanonica.png · stands in: venice (the overview's block labelled sanMarcoCanonica) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the canons' houses and the palace's north wing behind the church's apse (between the Rio di Palazzo and the Basilica's east end): plain brick, two storeys, tiled roof; its west (lower-left, lit) face toward the canons' yard with small round-arched windows and a door; its south (lower-right, shaded) face plain brick (the Doge's palace stands against it in the game, so mostly its roof and its west face are seen).
Footprint: 6 x 3 tiles, a diamond 144 x 72 px at 1:1. The lower-left face (WEST, lit) runs along 6 tiles, the lower-right face (SOUTH, shaded) along 3 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 36 px (about 2 storeys) + roof 12 px = 48 px above the diamond. The whole drawing at 1:1 is 144 x 120 px, 1.2 times as wide as it is tall: keep exactly that outline; drawn 4x it is 576 x 480.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything Gothic or Renaissance.
```

## Batch 3: Castello, the Arsenale and the Lido's abbey

8 drawings, first priority. Deliver as **Venice_Art_03.zip**: the PNGs below, each named as given, at the zip's root.

### 3.1  sanZaccaria  (landmark, 3 x 4 tiles)

Save as: **sanZaccaria.png** · spec sheet: pages/sanZaccaria.png · stands in: venice (the overview's block labelled sanZaccaria) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: San Zaccaria, the church of the Benedictine nuns who gave land for the Piazza: Romanesque brick, a tall nave, the FRONT on the WEST (lower-left, lit) onto its campo with a gable, a round window and one portal, small round-arched windows on the SOUTH flank (lower-right), a low campanile at its back SOUTH-EAST corner, where the shaded flank shows it (CONJECTURE: which corner).
Footprint: 3 x 4 tiles, a diamond 112 x 56 px at 1:1. The lower-left face (WEST, lit) runs along 3 tiles, the lower-right face (SOUTH, shaded) along 4 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 44 px (about 2.5 storeys) + roof 20 px = 64 px above the diamond. The whole drawing at 1:1 is 112 x 120 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 448 x 480.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the Renaissance white facade (15th c.).
```

### 3.2  bragora  (landmark, 3 x 3 tiles)

Save as: **bragora.png** · spec sheet: pages/bragora.png · stands in: venice (the overview's block labelled bragora) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: San Giovanni in Bragora, a small brick parish church: the FRONT on the WEST (lower-left) onto its campo with a gable and a round window, a bell-cote; the campo also runs along its north side.
Footprint: 3 x 3 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 3 tiles, the lower-right face (SOUTH, shaded) along 3 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 30 px (about 1.5 storeys) + roof 18 px = 48 px above the diamond. The whole drawing at 1:1 is 96 x 96 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 384.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the Gothic rebuilding (1475).
```

### 3.3  arsenaleGate  (landmark, 4 x 4 tiles)

Save as: **arsenaleGate.png** · spec sheet: pages/arsenaleGate.png · stands in: venice (the overview's block labelled arsenaleGate) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the Arsenale's water gate at the head of its rio: a plain BRICK wall across the head of the rio with ONE round-arched water gate and a timber grille, a crenellated wall-walk along its top, the tiled roofs of the slips showing behind it; NO towers (D8: no source for any); the gate faces SOUTH (lower-right) down the rio. LIKELY: a walled state yard existed by the early 13th century; CONJECTURE: the wall's and the gate's form.
Footprint: 4 x 4 tiles, a diamond 128 x 64 px at 1:1. The lower-left face (WEST, lit) runs along 4 tiles, the lower-right face (SOUTH, shaded) along 4 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 48 px (about 2.5 storeys) + roof 16 px = 64 px above the diamond. The whole drawing at 1:1 is 128 x 128 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 512 x 512.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: towers of any kind (D8), the Porta Magna (c. 1460) and its lions, the great towers of 1574, the Arsenale Nuovo.
```

### 3.4  arsenaleShed  (landmark, 4 x 4 tiles)

Save as: **arsenaleShed.png** · spec sheet: pages/arsenaleShed.png · stands in: venice (the overview's block labelled arsenaleShed) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the roofs of the Arsenale's covered slips seen over its wall (up-left of the gate): long low tiled gables on timber posts, a hull's stern under one.
Footprint: 4 x 4 tiles, a diamond 128 x 64 px at 1:1, the lower-left side (WEST, lit) along 4 tiles, the lower-right side (SOUTH, shaded) along 4 tiles. Open below: its posts (or columns, or piers) stand on the diamond's four corners (left, front, right and back). Nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the posts' diamond.
Height: posts 20 px + roof 16 px = 36 px above the diamond. The whole drawing at 1:1 is 128 x 100 px, 1.3 times as wide as it is tall: keep exactly that outline; drawn 4x it is 512 x 400.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the vast 16th-century tese.
```

### 3.5  vHullOnStocks  (landmark, 4 x 2 tiles)

Save as: **vHullOnStocks.png** · spec sheet: pages/vHullOnStocks.png · stands in: venice (the overview's block labelled vHullOnStocks) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a ship's hull on the stocks in a squero (boatyard) on the Rio dell'Arsenale: keel on blocks, ribs half planked, a timber scaffold and props, a ladder; long axis running down to the right (beside the rio).
Footprint: 4 x 2 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 4 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 20 px (about 1 storey) + roof 16 px = 36 px above the diamond. The whole drawing at 1:1 is 96 x 84 px, 1.1 times as wide as it is tall: keep exactly that outline; drawn 4x it is 384 x 336.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: a modern squero shed, a gondola.
```

### 3.6  sanNicolo  (landmark, 3 x 5 tiles)

Save as: **sanNicolo.png** · spec sheet: pages/sanNicolo.png · stands in: lido (the overview's block labelled sanNicolo) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: San Nicolo al Lido, the monastery church that held the relics of St Nicholas (since 1100), protector of the fleet: Romanesque BRICK, long axis running down to the left, the FRONT on the WNW (lower-left, lit) toward the lagoon with a gabled portal and a round window, the long SSW flank (lower-right, shaded) with small round-arched windows and buttress strips, the apse to the sea side (not seen).
Footprint: 3 x 5 tiles, a diamond 128 x 64 px at 1:1. The lower-left face (WNW, lit) runs along 3 tiles, the lower-right face (SSW, shaded) along 5 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 40 px (about 2 storeys) + roof 20 px = 60 px above the diamond. The whole drawing at 1:1 is 128 x 124 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 512 x 496.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the 16th-century church and cloister, the Baroque campanile (1626-29).
```

### 3.7  sanNicoloCampanile  (landmark, 2 x 2 tiles)

Save as: **sanNicoloCampanile.png** · spec sheet: pages/sanNicoloCampanile.png · stands in: lido (the overview's block labelled sanNicoloCampanile) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the monastery campanile: a plain brick shaft, a round-arched belfry, a low pyramid roof.
Footprint: 2 x 2 tiles, a diamond 64 x 32 px at 1:1. The lower-left face (WNW, lit) runs along 2 tiles, the lower-right face (SSW, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 96 px (about 5.5 storeys) + roof 24 px = 120 px above the diamond. The whole drawing at 1:1 is 64 x 152 px, 2.4 times as tall as it is wide: keep exactly that outline; drawn 4x it is 256 x 608.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the Baroque campanile.
```

### 3.8  sanNicoloMonastery  (landmark, 4 x 4 tiles)

Save as: **sanNicoloMonastery.png** · spec sheet: pages/sanNicoloMonastery.png · stands in: lido (the overview's block labelled sanNicoloMonastery) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the Benedictine monastery round a cloister: brick ranges with small windows and tiled roofs, seen from outside; a gate on the SSW (lower-right) face.
Footprint: 4 x 4 tiles, a diamond 128 x 64 px at 1:1. The lower-left face (WNW, lit) runs along 4 tiles, the lower-right face (SSW, shaded) along 4 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 26 px (about 1.5 storeys) + roof 12 px = 38 px above the diamond. The whole drawing at 1:1 is 128 x 102 px, 1.3 times as wide as it is tall: keep exactly that outline; drawn 4x it is 512 x 408.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the 16th-century cloister.
```

## Batch 4: the low buildings placed most, a tall house, the knight's kit

9 drawings, first priority. Deliver as **Venice_Art_04.zip**: the PNGs below, each named as given, at the zip's root.

### 4.1  vl1x1a  (house, 1 x 1 tiles)

Save as: **vl1x1a.png** · spec sheet: pages/vl1x1a.png · stands in: venice x8 (the overview's block labelled vl1x1a) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (14 px above the ground), 1 x 1 tiles: a brick pier of a yard wall with a coping and a mooring ring.
Footprint: 1 x 1 tile, a diamond 32 x 16 px at 1:1. The lower-left face (WEST, lit) runs along 1 tile, the lower-right face (SOUTH, shaded) along 1 tile. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 0 px = 14 px above the diamond. The whole drawing at 1:1 is 32 x 30 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 128 x 120.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 4.2  vl1x1b  (house, 1 x 1 tiles)

Save as: **vl1x1b.png** · spec sheet: pages/vl1x1b.png · stands in: venice x6 (the overview's block labelled vl1x1b) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (22 px above the ground), 1 x 1 tiles: a privy or a wood store: a tiny timber hut with a tiled roof.
Footprint: 1 x 1 tile, a diamond 32 x 16 px at 1:1. The lower-left face (WEST, lit) runs along 1 tile, the lower-right face (SOUTH, shaded) along 1 tile. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 8 px = 22 px above the diamond. The whole drawing at 1:1 is 32 x 38 px, 1.2 times as tall as it is wide: keep exactly that outline; drawn 4x it is 128 x 152.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 4.3  vl1x2a  (house, 1 x 2 tiles)

Save as: **vl1x2a.png** · spec sheet: pages/vl1x2a.png · stands in: venice x12 (the overview's block labelled vl1x2a) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (14 px above the ground), 1 x 2 tiles: a yard wall with a small door, a brick coping.
Footprint: 1 x 2 tiles, a diamond 48 x 24 px at 1:1. The lower-left face (WEST, lit) runs along 1 tile, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 0 px = 14 px above the diamond. The whole drawing at 1:1 is 48 x 38 px, 1.3 times as wide as it is tall: keep exactly that outline; drawn 4x it is 192 x 152.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 4.4  vl2x1a  (house, 2 x 1 tiles)

Save as: **vl2x1a.png** · spec sheet: pages/vl2x1a.png · stands in: venice x14 (the overview's block labelled vl2x1a) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (14 px above the ground), 2 x 1 tiles: a yard wall with an arched gate, a brick coping, a vine over it.
Footprint: 2 x 1 tiles, a diamond 48 x 24 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 1 tile. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 0 px = 14 px above the diamond. The whole drawing at 1:1 is 48 x 38 px, 1.3 times as wide as it is tall: keep exactly that outline; drawn 4x it is 192 x 152.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 4.5  vl2x1b  (house, 2 x 1 tiles)

Save as: **vl2x1b.png** · spec sheet: pages/vl2x1b.png · stands in: venice x11 (the overview's block labelled vl2x1b) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (22 px above the ground), 2 x 1 tiles: a lean-to shed against a wall: timber posts, a tiled roof.
Footprint: 2 x 1 tiles, a diamond 48 x 24 px at 1:1, the lower-left side (WEST, lit) along 2 tiles, the lower-right side (SOUTH, shaded) along 1 tile. Open below: its posts (or columns, or piers) stand on the diamond's four corners (left, front, right and back). Nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the posts' diamond.
Height: posts 14 px + roof 8 px = 22 px above the diamond. The whole drawing at 1:1 is 48 x 46 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 192 x 184.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 4.6  vl3x3a  (house, 3 x 3 tiles)

Save as: **vl3x3a.png** · spec sheet: pages/vl3x3a.png · stands in: venice x15 (the overview's block labelled vl3x3a) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (22 px above the ground), 3 x 3 tiles: a walled yard: a brick wall with a tiled coping round a yard, a lean-to shed in one corner, a woodpile.
Footprint: 3 x 3 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 3 tiles, the lower-right face (SOUTH, shaded) along 3 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 8 px = 22 px above the diamond. The whole drawing at 1:1 is 96 x 70 px, 1.4 times as wide as it is tall: keep exactly that outline; drawn 4x it is 384 x 280.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 4.7  vh4x2b  (house, 4 x 2 tiles)

Save as: **vh4x2b.png** · spec sheet: pages/vh4x2b.png · stands in: venice x6 (the overview's block labelled vh4x2b) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian house of about 1200, 4 x 2 tiles: two storeys, the upper one with a timber gallery (a liago) on one face, an outside stair, a roof of curved tiles.
Footprint: 4 x 2 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 4 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 36 px (about 2 storeys) + roof 12 px = 48 px above the diamond. The whole drawing at 1:1 is 96 x 96 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 384.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Gothic ogee windows, funnel chimneys and altane (15th-century paintings), uniform tall facades, plaster in modern colours.
```

### 4.8  kitSurcoat  (a piece of the knight's kit)

Save as: **kitSurcoat.png** · spec sheet: pages/kitSurcoat.png · fitted into 14 x 10 at (0, 0) of its 14 x 11 frame (its base on the anchor row) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a folded off-white (#e6d7ab, never pure white) surcoat with a red cross, lying on the ground
Size: 14 x 10 px at 1:1, 1.4 times as wide as it is tall; drawn 4x it is 56 x 40. The import script scales the whole drawing to fit that box, lying on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): walls and stone #d8c99b #89947f #e6d7ab; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: a modern T-shirt.
```

### 4.9  kitLance  (a piece of the knight's kit)

Save as: **kitLance.png** · spec sheet: pages/kitLance.png · fitted into 20 x 7 at (0, 0) of its 20 x 8 frame (its base on the anchor row) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: an ash lance with a pennon, lying on the ground
Size: 20 x 7 px at 1:1, 2.9 times as wide as it is tall; drawn 4x it is 80 x 28. The import script scales the whole drawing to fit that box, lying on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): timber #8e5b3b #5b5044 #c7a983; walls and stone #d8c99b #89947f #e6d7ab; outlines in the inks.
Avoid: a tournament lance with a vamplate.
```

## Batch 5: the ships

7 drawings, first priority. Deliver as **Venice_Art_05.zip**: the PNGs below, each named as given, at the zip's root.

### 5.1  vGalleyI  (ship, 6 x 1 tiles)

Save as: **vGalleyI.png** · spec sheet: pages/vGalleyI.png · stands in: venice x4 (the overview's block labelled vGalleyI) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a war galley of 1202: long, low, many oars raised in a row, one mast with a lateen yard lowered, a spur at the bow, a raised fighting castle aft; long axis running down to the right (moored stern-to a pier). PLAIN (summer 1202, nothing loaded): no horses aboard, no shields on the rails, no pennants, sails furled on lowered yards.
Footprint: 6 x 1 tiles, a diamond 112 x 56 px at 1:1. The hull alone, its length running from the upper left down to the lower right, its broadside the lower-left face, stern to bow (the spur included) reaching both sides of the frame; its keel sits on the diamond's two lower edges. No sea, water, ripples, reflection or shadow: the game draws the water.
Faces: the lower-left (WEST, lit), the lower-right (SOUTH, shaded).
Height: the hull and its masts reach 56 px above the diamond. The whole drawing at 1:1 is 112 x 112 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 448 x 448.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Renaissance galleasses, the Bucintoro, cannon.
```

### 5.2  vGalleyJ  (ship, 1 x 6 tiles)

Save as: **vGalleyJ.png** · spec sheet: pages/vGalleyJ.png · stands in: lido (the overview's block labelled vGalleyJ) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a war galley of 1202: long, low, many oars raised in a row, one mast with a lateen yard lowered, a spur at the bow, a raised fighting castle aft; long axis running down to the left (moored along a jetty). PLAIN (summer 1202, nothing loaded): no horses aboard, no shields on the rails, no pennants, sails furled on lowered yards.
Footprint: 1 x 6 tiles, a diamond 112 x 56 px at 1:1. The hull alone, its length running from the upper right down to the lower left, its broadside the lower-right face, stern to bow (the spur included) reaching both sides of the frame; its keel sits on the diamond's two lower edges. No sea, water, ripples, reflection or shadow: the game draws the water.
Faces: the lower-left (WNW, lit), the lower-right (SSW, shaded).
Height: the hull and its masts reach 56 px above the diamond. The whole drawing at 1:1 is 112 x 112 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 448 x 448.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Renaissance galleasses, the Bucintoro, cannon.
```

### 5.3  vDogeGalleyJ  (ship, 1 x 6 tiles)

Save as: **vDogeGalleyJ.png** · spec sheet: pages/vDogeGalleyJ.png · stands in: lido (the overview's block labelled vDogeGalleyJ) · certainty: KNOWN

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the Doge's galley (Clari 13: all vermilion, a pavilion of vermilion samite spread over him): VERMILION hull and oars (raised), a vermilion pavilion at the stern, one mast with its yard lowered; long axis running down to the left, moored along the jetty. The cross is on nothing yet (he takes it in 3.4).
Footprint: 1 x 6 tiles, a diamond 112 x 56 px at 1:1. The hull alone, its length running from the upper right down to the lower left, its broadside the lower-right face, stern to bow (the spur included) reaching both sides of the frame; its keel sits on the diamond's two lower edges. No sea, water, ripples, reflection or shadow: the game draws the water.
Faces: the lower-left (WNW, lit), the lower-right (SSW, shaded).
Height: the hull and its masts reach 60 px above the diamond. The whole drawing at 1:1 is 112 x 116 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 448 x 464.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the Bucintoro (13th-14th c.), gold leaf everywhere.
```

### 5.4  vTransportI  (ship, 4 x 2 tiles)

Save as: **vTransportI.png** · spec sheet: pages/vTransportI.png · stands in: venice x3 (the overview's block labelled vTransportI) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian horse transport (uissier) of 1202: broad round hull, TWO decks, a DOOR low in the hull's broadside (its ramp raised against the hull), two masts with lateen yards lowered; long axis running down to the right (moored stern-to a pier). PLAIN (summer 1202, nothing loaded): no horses aboard, no shields on the rails, no pennants, sails furled on lowered yards.
Footprint: 4 x 2 tiles, a diamond 96 x 48 px at 1:1. The hull alone, its length running from the upper left down to the lower right, its broadside the lower-left face, stern to bow (the spur included) reaching both sides of the frame; its keel sits on the diamond's two lower edges. No sea, water, ripples, reflection or shadow: the game draws the water.
Faces: the lower-left (WEST, lit), the lower-right (SOUTH, shaded).
Height: the hull and its masts reach 80 px above the diamond. The whole drawing at 1:1 is 96 x 128 px, 1.3 times as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 512.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: three-masted carracks, square sails, cannon ports, any later ship.
```

### 5.5  vTransportJ  (ship, 2 x 4 tiles)

Save as: **vTransportJ.png** · spec sheet: pages/vTransportJ.png · stands in: lido (the overview's block labelled vTransportJ) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian horse transport (uissier) of 1202: broad round hull, TWO decks, a DOOR low in the hull's broadside (its ramp raised against the hull), two masts with lateen yards lowered; long axis running down to the left (moored along a jetty). PLAIN (summer 1202, nothing loaded): no horses aboard, no shields on the rails, no pennants, sails furled on lowered yards.
Footprint: 2 x 4 tiles, a diamond 96 x 48 px at 1:1. The hull alone, its length running from the upper right down to the lower left, its broadside the lower-right face, stern to bow (the spur included) reaching both sides of the frame; its keel sits on the diamond's two lower edges. No sea, water, ripples, reflection or shadow: the game draws the water.
Faces: the lower-left (WNW, lit), the lower-right (SSW, shaded).
Height: the hull and its masts reach 80 px above the diamond. The whole drawing at 1:1 is 96 x 128 px, 1.3 times as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 512.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: three-masted carracks, square sails, cannon ports, any later ship.
```

### 5.6  vRoundShipI  (ship, 5 x 2 tiles)

Save as: **vRoundShipI.png** · spec sheet: pages/vRoundShipI.png · stands in: venice x2 (the overview's block labelled vRoundShipI) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a great ship (nave), the bishops' kind: round hull, castles fore and aft, TWO masts with lateen yards lowered, two quarter rudders at the stern; long axis running down to the right (moored stern-to a pier). PLAIN (summer 1202, nothing loaded): no horses aboard, no shields on the rails, no pennants, sails furled on lowered yards.
Footprint: 5 x 2 tiles, a diamond 112 x 56 px at 1:1. The hull alone, its length running from the upper left down to the lower right, its broadside the lower-left face, stern to bow (the spur included) reaching both sides of the frame; its keel sits on the diamond's two lower edges. No sea, water, ripples, reflection or shadow: the game draws the water.
Faces: the lower-left (WEST, lit), the lower-right (SOUTH, shaded).
Height: the hull and its masts reach 92 px above the diamond. The whole drawing at 1:1 is 112 x 148 px, 1.3 times as tall as it is wide: keep exactly that outline; drawn 4x it is 448 x 592.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: square-rigged cogs, carracks, gun decks.
```

### 5.7  vRoundShipJ  (ship, 2 x 5 tiles)

Save as: **vRoundShipJ.png** · spec sheet: pages/vRoundShipJ.png · stands in: lido (the overview's block labelled vRoundShipJ) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a great ship (nave), the bishops' kind: round hull, castles fore and aft, TWO masts with lateen yards lowered, two quarter rudders at the stern; long axis running down to the left (moored along a jetty). PLAIN (summer 1202, nothing loaded): no horses aboard, no shields on the rails, no pennants, sails furled on lowered yards.
Footprint: 2 x 5 tiles, a diamond 112 x 56 px at 1:1. The hull alone, its length running from the upper right down to the lower left, its broadside the lower-right face, stern to bow (the spur included) reaching both sides of the frame; its keel sits on the diamond's two lower edges. No sea, water, ripples, reflection or shadow: the game draws the water.
Faces: the lower-left (WNW, lit), the lower-right (SSW, shaded).
Height: the hull and its masts reach 92 px above the diamond. The whole drawing at 1:1 is 112 x 148 px, 1.3 times as tall as it is wide: keep exactly that outline; drawn 4x it is 448 x 592.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: square-rigged cogs, carracks, gun decks.
```

## Batch 6: inside San Marco: walls and piers

7 drawings, first priority. Deliver as **Venice_Art_06.zip**: the PNGs below, each named as given, at the zip's root.

### 6.1  smWallN  (interior, 2 x 4 tiles)

Save as: **smWallN.png** · spec sheet: pages/smWallN.png · stands in: stMarks x6 (the overview's block labelled smWallN) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the north wall inside the Basilica, seen from the nave (its lower-right face): marble revetment to head height, above it a GOLD-ground mosaic band of standing saints, round arches toward the north aisle. Its lower-left face is the end of the wall piece (marble, plain).
Footprint: 2 x 4 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 4 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 100 px (about 5.5 storeys) + roof 12 px = 112 px above the diamond. The whole drawing at 1:1 is 96 x 160 px, 1.7 times as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 640.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; gold #d2b06d #8e5b3b #e3cc98; outlines in the inks.
Avoid: Gothic tracery, Renaissance altars.
```

### 6.2  smWallE  (interior, 4 x 2 tiles)

Save as: **smWallE.png** · spec sheet: pages/smWallE.png · stands in: stMarks x4 (the overview's block labelled smWallE) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the east wall beside the apse, seen from the nave (its lower-left face): marble revetment, gold mosaic above. Its lower-right face is the end of the wall piece.
Footprint: 4 x 2 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 4 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 100 px (about 5.5 storeys) + roof 12 px = 112 px above the diamond. The whole drawing at 1:1 is 96 x 160 px, 1.7 times as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 640.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; gold #d2b06d #8e5b3b #e3cc98; outlines in the inks.
Avoid: Gothic tracery, Renaissance altars.
```

### 6.3  smCutS  (interior, 2 x 4 tiles)

Save as: **smCutS.png** · spec sheet: pages/smCutS.png · stands in: stMarks x6 (the overview's block labelled smCutS) · certainty: ADAPTATION

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the south wall cut away (a doll's-house cut, ADAPTATION): a marble base course and the bases of the wall arcading, 16 px high, inside the footprint. The lower-right face (outside, shaded) plain brick and stone footing; the upper-left face cannot be seen; the top is the cut, drawn as the wall's section (brick core, marble skin both sides).
Footprint: 2 x 4 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 4 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 2 px = 16 px above the diamond. The whole drawing at 1:1 is 96 x 64 px, 1.5 times as wide as it is tall: keep exactly that outline; drawn 4x it is 384 x 256.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: a full wall.
```

### 6.4  smCutW  (interior, 4 x 2 tiles)

Save as: **smCutW.png** · spec sheet: pages/smCutW.png · stands in: stMarks x3 (the overview's block labelled smCutW) · certainty: ADAPTATION

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the west (narthex) wall cut away (a doll's-house cut, ADAPTATION): a marble base course and the bases of the wall arcading, 16 px high, inside the footprint. The lower-left face (outside, lit) plain brick and stone footing; the upper-right face cannot be seen; the top is the cut, drawn as the wall's section (brick core, marble skin both sides).
Footprint: 4 x 2 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 4 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 2 px = 16 px above the diamond. The whole drawing at 1:1 is 96 x 64 px, 1.5 times as wide as it is tall: keep exactly that outline; drawn 4x it is 384 x 256.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: a full wall.
```

### 6.5  smCutW3  (interior, 3 x 2 tiles)

Save as: **smCutW3.png** · spec sheet: pages/smCutW3.png · stands in: stMarks (the overview's block labelled smCutW3) · certainty: ADAPTATION

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the west (narthex) wall cut away beside the west door, 3 tiles long (a doll's-house cut, ADAPTATION): a marble base course and the bases of the wall arcading, 16 px high, inside the footprint. The lower-left face (outside, lit) plain brick and stone footing; the upper-right face cannot be seen; the top is the cut, drawn as the wall's section (brick core, marble skin both sides).
Footprint: 3 x 2 tiles, a diamond 80 x 40 px at 1:1. The lower-left face (WEST, lit) runs along 3 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 2 px = 16 px above the diamond. The whole drawing at 1:1 is 80 x 56 px, 1.4 times as wide as it is tall: keep exactly that outline; drawn 4x it is 320 x 224.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: a full wall.
```

### 6.6  smPier  (interior, 1 x 1 tiles)

Save as: **smPier.png** · spec sheet: pages/smPier.png · stands in: stMarks x2 (the overview's block labelled smPier) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: one of the four great piers of the central dome, drawn slim (a clustered marble pier with an arch springing from it and a hanging lamp) so it hides little of the crowd.
Footprint: 1 x 1 tile, a diamond 32 x 16 px at 1:1. The lower-left face (WEST, lit) runs along 1 tile, the lower-right face (SOUTH, shaded) along 1 tile. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 64 px (about 3.5 storeys) + roof 8 px = 72 px above the diamond. The whole drawing at 1:1 is 32 x 88 px, 2.8 times as tall as it is wide: keep exactly that outline; drawn 4x it is 128 x 352.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: a single round column.
```

### 6.7  smPierCut  (interior, 1 x 1 tiles)

Save as: **smPierCut.png** · spec sheet: pages/smPierCut.png · stands in: stMarks x2 (the overview's block labelled smPierCut) · certainty: ADAPTATION

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: one of the two SOUTH piers of the crossing, cut away at the base like the south wall (a doll's-house cut, ADAPTATION): the clustered pier's base, inside the footprint, the top drawn as its section, so it hides nobody in the nave.
Footprint: 1 x 1 tile, a diamond 32 x 16 px at 1:1. The lower-left face (WEST, lit) runs along 1 tile, the lower-right face (SOUTH, shaded) along 1 tile. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 2 px = 16 px above the diamond. The whole drawing at 1:1 is 32 x 32 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 128 x 128.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: a whole pier.
```

## Batch 7: inside San Marco: the furnishings, and the lagoon backdrop

5 drawings, first priority. Deliver as **Venice_Art_07.zip**: the PNGs below, each named as given, at the zip's root.

### 7.1  smScreen  (interior, 4 x 1 tiles)

Save as: **smScreen.png** · spec sheet: pages/smScreen.png · stands in: stMarks x2 (the overview's block labelled smScreen) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a low marble chancel screen: carved slabs between small columns.
Footprint: 4 x 1 tiles, a diamond 80 x 40 px at 1:1. The lower-left face (WEST, lit) runs along 4 tiles, the lower-right face (SOUTH, shaded) along 1 tile. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 16 px (lower than one storey) + roof 0 px = 16 px above the diamond. The whole drawing at 1:1 is 80 x 56 px, 1.4 times as wide as it is tall: keep exactly that outline; drawn 4x it is 320 x 224.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the 1394 iconostasis with its statues.
```

### 7.2  smAmbo  (interior, 2 x 2 tiles)

Save as: **smAmbo.png** · spec sheet: pages/smAmbo.png · stands in: stMarks (the overview's block labelled smAmbo) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the raised ambo (a pulpit on small columns with a short stair) on the south side before the chancel, from which the Doge spoke to the people (Villehardouin p. 17 names no place; the form and the side are CONJECTURE).
Footprint: 2 x 2 tiles, a diamond 64 x 32 px at 1:1, the lower-left side (WEST, lit) along 2 tiles, the lower-right side (SOUTH, shaded) along 2 tiles. Open below: its posts (or columns, or piers) stand on the diamond's four corners (left, front, right and back). Nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the posts' diamond.
Height: posts 32 px + roof 8 px = 40 px above the diamond. The whole drawing at 1:1 is 64 x 72 px, 1.1 times as tall as it is wide: keep exactly that outline; drawn 4x it is 256 x 288.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: the 14th-century double pulpits as they are now.
```

### 7.3  smApse  (interior, 6 x 3 tiles)

Save as: **smApse.png** · spec sheet: pages/smApse.png · stands in: stMarks (the overview's block labelled smApse) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the apse (its lower-left face toward the nave): a GOLD half-dome with Christ enthroned in mosaic over a marble wall; the altar under it is another drawing (the ciborium over the high altar), so the apse shows no altar and no Pala d'Oro.
Footprint: 6 x 3 tiles, a diamond 144 x 72 px at 1:1. The lower-left face (WEST, lit) runs along 6 tiles, the lower-right face (SOUTH, shaded) along 3 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 88 px (about 5 storeys) + roof 16 px = 104 px above the diamond. The whole drawing at 1:1 is 144 x 176 px, 1.2 times as tall as it is wide: keep exactly that outline; drawn 4x it is 576 x 704.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; gold #d2b06d #8e5b3b #e3cc98; outlines in the inks.
Avoid: the 1506 remake as it is now, later altars.
```

### 7.4  smCiborium  (interior, 2 x 2 tiles)

Save as: **smCiborium.png** · spec sheet: pages/smCiborium.png · stands in: stMarks (the overview's block labelled smCiborium) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the ciborium over the high altar: a canopy on four columns; on the altar under it the PALA D'ORO (the 1105 enamel altarpiece, the only place it is drawn), a low golden panel.
Footprint: 2 x 2 tiles, a diamond 64 x 32 px at 1:1, the lower-left side (WEST, lit) along 2 tiles, the lower-right side (SOUTH, shaded) along 2 tiles. Open below: its posts (or columns, or piers) stand on the diamond's four corners (left, front, right and back). Nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the posts' diamond.
Height: posts 48 px + roof 16 px = 64 px above the diamond. The whole drawing at 1:1 is 64 x 96 px, 1.5 times as tall as it is wide: keep exactly that outline; drawn 4x it is 256 x 384.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; gold #d2b06d #8e5b3b #e3cc98; outlines in the inks.
Avoid: the Baroque altars, the Pala as enlarged in 1209 and 1345.
```

### 7.5  terrainBackdrop  (the backdrop (opaque, seamless))

Save as: **terrainBackdrop.png** · spec sheet: pages/terrainBackdrop.png · certainty: LIKELY

```text
A seamless tileable pixel-art texture, OPAQUE edge to edge (no transparency), on a square canvas of 1024 x 1024 px: it repeats left-right and top-bottom with no visible seam.
What: the lagoon seen past the map: water only, NO HORIZON and no islands (the engine tiles it in BOTH axes as a TilingSprite): it must tile seamlessly left-right and top-bottom
Deep green-grey lagoon water, small ripple strokes lying flat as on the game's isometric water; hard pixel edges, no gradient.
Colours (each ramp base, shade, light): deep water #107087 #0c566c #168fa8.
Size: 128 x 128 px in the game; the import script reduces the 1024 x 1024 canvas to it.
Avoid: a horizon line, islands, sky; tropical blue.
```

## Batch 8: the Venetian houses

8 drawings, next priority. Deliver as **Venice_Art_08.zip**: the PNGs below, each named as given, at the zip's root.

### 8.1  vh2x2b  (house, 2 x 2 tiles)

Save as: **vh2x2b.png** · spec sheet: pages/vh2x2b.png · stands in: venice (the overview's block labelled vh2x2b) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian house of about 1200, 2 x 2 tiles: two storeys, the upper one with a timber gallery (a liago) on one face, an outside stair, a roof of curved tiles.
Footprint: 2 x 2 tiles, a diamond 64 x 32 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 36 px (about 2 storeys) + roof 12 px = 48 px above the diamond. The whole drawing at 1:1 is 64 x 80 px, 1.2 times as tall as it is wide: keep exactly that outline; drawn 4x it is 256 x 320.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Gothic ogee windows, funnel chimneys and altane (15th-century paintings), uniform tall facades, plaster in modern colours.
```

### 8.2  vh2x3b  (house, 2 x 3 tiles)

Save as: **vh2x3b.png** · spec sheet: pages/vh2x3b.png · stands in: venice (the overview's block labelled vh2x3b) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian house of about 1200, 2 x 3 tiles: two storeys, the upper one with a timber gallery (a liago) on one face, an outside stair, a roof of curved tiles.
Footprint: 2 x 3 tiles, a diamond 80 x 40 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 3 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 36 px (about 2 storeys) + roof 12 px = 48 px above the diamond. The whole drawing at 1:1 is 80 x 88 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 320 x 352.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Gothic ogee windows, funnel chimneys and altane (15th-century paintings), uniform tall facades, plaster in modern colours.
```

### 8.3  vh2x4b  (house, 2 x 4 tiles)

Save as: **vh2x4b.png** · spec sheet: pages/vh2x4b.png · stands in: venice x3 (the overview's block labelled vh2x4b) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian house of about 1200, 2 x 4 tiles: two storeys, the upper one with a timber gallery (a liago) on one face, an outside stair, a roof of curved tiles.
Footprint: 2 x 4 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 4 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 36 px (about 2 storeys) + roof 12 px = 48 px above the diamond. The whole drawing at 1:1 is 96 x 96 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 384.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Gothic ogee windows, funnel chimneys and altane (15th-century paintings), uniform tall facades, plaster in modern colours.
```

### 8.4  vh2x4c  (house, 2 x 4 tiles)

Save as: **vh2x4c.png** · spec sheet: pages/vh2x4c.png · stands in: venice x4 (the overview's block labelled vh2x4c) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian house of about 1200, 2 x 4 tiles: two storeys, a water door and a narrow arched loggia over it, a chimney pot of the plain early kind, a roof of curved tiles.
Footprint: 2 x 4 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 4 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 36 px (about 2 storeys) + roof 12 px = 48 px above the diamond. The whole drawing at 1:1 is 96 x 96 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 384.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Gothic ogee windows, funnel chimneys and altane (15th-century paintings), uniform tall facades, plaster in modern colours.
```

### 8.5  vh3x3a  (house, 3 x 3 tiles)

Save as: **vh3x3a.png** · spec sheet: pages/vh3x3a.png · stands in: venice x4 (the overview's block labelled vh3x3a) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian house of about 1200, 3 x 3 tiles: a casa-fondaco (merchant house and store): a ground-floor portico of narrow stilted round arches, a loggia above, two storeys, a roof of curved tiles.
Footprint: 3 x 3 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 3 tiles, the lower-right face (SOUTH, shaded) along 3 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 40 px (about 2 storeys) + roof 16 px = 56 px above the diamond. The whole drawing at 1:1 is 96 x 104 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 416.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Gothic ogee windows, funnel chimneys and altane (15th-century paintings), uniform tall facades, plaster in modern colours.
```

### 8.6  vh3x3b  (house, 3 x 3 tiles)

Save as: **vh3x3b.png** · spec sheet: pages/vh3x3b.png · stands in: venice x4 (the overview's block labelled vh3x3b) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian house of about 1200, 3 x 3 tiles: a courtyard house: two storeys round a small court with a wellhead, the court glimpsed over the front range, a roof of curved tiles.
Footprint: 3 x 3 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 3 tiles, the lower-right face (SOUTH, shaded) along 3 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 40 px (about 2 storeys) + roof 16 px = 56 px above the diamond. The whole drawing at 1:1 is 96 x 104 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 416.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Gothic ogee windows, funnel chimneys and altane (15th-century paintings), uniform tall facades, plaster in modern colours.
```

### 8.7  vh4x2a  (house, 4 x 2 tiles)

Save as: **vh4x2a.png** · spec sheet: pages/vh4x2a.png · stands in: venice x3 (the overview's block labelled vh4x2a) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian house of about 1200, 4 x 2 tiles: two storeys of brick with stone sills, a shop on the ground floor with timber shutters, an arched door, a roof of curved tiles (coppi).
Footprint: 4 x 2 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 4 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 36 px (about 2 storeys) + roof 12 px = 48 px above the diamond. The whole drawing at 1:1 is 96 x 96 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 384.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Gothic ogee windows, funnel chimneys and altane (15th-century paintings), uniform tall facades, plaster in modern colours.
```

### 8.8  vh4x2c  (house, 4 x 2 tiles)

Save as: **vh4x2c.png** · spec sheet: pages/vh4x2c.png · stands in: venice x3 (the overview's block labelled vh4x2c) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a Venetian house of about 1200, 4 x 2 tiles: two storeys, a water door and a narrow arched loggia over it, a chimney pot of the plain early kind, a roof of curved tiles.
Footprint: 4 x 2 tiles, a diamond 96 x 48 px at 1:1. The lower-left face (WEST, lit) runs along 4 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 36 px (about 2 storeys) + roof 12 px = 48 px above the diamond. The whole drawing at 1:1 is 96 x 96 px, about as tall as it is wide: keep exactly that outline; drawn 4x it is 384 x 384.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: Gothic ogee windows, funnel chimneys and altane (15th-century paintings), uniform tall facades, plaster in modern colours.
```

## Batch 9: the other low buildings and the barges

7 drawings, next priority. Deliver as **Venice_Art_09.zip**: the PNGs below, each named as given, at the zip's root.

### 9.1  vl2x2a  (house, 2 x 2 tiles)

Save as: **vl2x2a.png** · spec sheet: pages/vl2x2a.png · stands in: venice (the overview's block labelled vl2x2a) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (22 px above the ground), 2 x 2 tiles: a brick store with one door and a tiled roof.
Footprint: 2 x 2 tiles, a diamond 64 x 32 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 8 px = 22 px above the diamond. The whole drawing at 1:1 is 64 x 54 px, 1.2 times as wide as it is tall: keep exactly that outline; drawn 4x it is 256 x 216.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 9.2  vl2x2b  (house, 2 x 2 tiles)

Save as: **vl2x2b.png** · spec sheet: pages/vl2x2b.png · stands in: venice (the overview's block labelled vl2x2b) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (14 px above the ground), 2 x 2 tiles: a yard wall round a cistern: brick wall with a coping, the wellhead seen over it.
Footprint: 2 x 2 tiles, a diamond 64 x 32 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 0 px = 14 px above the diamond. The whole drawing at 1:1 is 64 x 46 px, 1.4 times as wide as it is tall: keep exactly that outline; drawn 4x it is 256 x 184.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 9.3  vl2x3a  (house, 2 x 3 tiles)

Save as: **vl2x3a.png** · spec sheet: pages/vl2x3a.png · stands in: venice x3 (the overview's block labelled vl2x3a) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (22 px above the ground), 2 x 3 tiles: a timber shed along a yard wall, a tiled lean-to roof.
Footprint: 2 x 3 tiles, a diamond 80 x 40 px at 1:1. The lower-left face (WEST, lit) runs along 2 tiles, the lower-right face (SOUTH, shaded) along 3 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 8 px = 22 px above the diamond. The whole drawing at 1:1 is 80 x 62 px, 1.3 times as wide as it is tall: keep exactly that outline; drawn 4x it is 320 x 248.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 9.4  vl3x2a  (house, 3 x 2 tiles)

Save as: **vl3x2a.png** · spec sheet: pages/vl3x2a.png · stands in: venice x5 (the overview's block labelled vl3x2a) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (22 px above the ground), 3 x 2 tiles: a timber shed with a tiled lean-to roof, a door and a stack of barrels.
Footprint: 3 x 2 tiles, a diamond 80 x 40 px at 1:1. The lower-left face (WEST, lit) runs along 3 tiles, the lower-right face (SOUTH, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 14 px (lower than one storey) + roof 8 px = 22 px above the diamond. The whole drawing at 1:1 is 80 x 62 px, 1.3 times as wide as it is tall: keep exactly that outline; drawn 4x it is 320 x 248.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 9.5  vl3x2b  (house, 3 x 2 tiles)

Save as: **vl3x2b.png** · spec sheet: pages/vl3x2b.png · stands in: venice (the overview's block labelled vl3x2b) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: LOW (22 px above the ground), 3 x 2 tiles: a boat-house: a low tiled roof on brick piers over a slip, a sandolo inside.
Footprint: 3 x 2 tiles, a diamond 80 x 40 px at 1:1, the lower-left side (WEST, lit) along 3 tiles, the lower-right side (SOUTH, shaded) along 2 tiles. Open below: its posts (or columns, or piers) stand on the diamond's four corners (left, front, right and back). Nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the posts' diamond.
Height: posts 12 px + roof 10 px = 22 px above the diamond. The whole drawing at 1:1 is 80 x 62 px, 1.3 times as wide as it is tall: keep exactly that outline; drawn 4x it is 320 x 248.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: anything taller than the frame; a house front; funnel chimneys.
```

### 9.6  vBargeI  (boat, 3 x 1 tiles)

Save as: **vBargeI.png** · spec sheet: pages/vBargeI.png · stands in: venice (the overview's block labelled vBargeI) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a flat lagoon barge loaded with sacks of biscuit, casks of water and bread baskets, a pole and an oar; long axis running down to the right.
Footprint: 3 x 1 tiles, a diamond 64 x 32 px at 1:1. The hull alone, its length running from the upper left down to the lower right, its broadside the lower-left face, stern to bow (the spur included) reaching both sides of the frame; its keel sits on the diamond's two lower edges. No sea, water, ripples, reflection or shadow: the game draws the water.
Faces: the lower-left (WEST, lit), the lower-right (SOUTH, shaded).
Height: the hull and its masts reach 14 px above the diamond. The whole drawing at 1:1 is 64 x 46 px, 1.4 times as wide as it is tall: keep exactly that outline; drawn 4x it is 256 x 184.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: a gondola, motor boats.
```

### 9.7  vBargeJ  (boat, 1 x 3 tiles)

Save as: **vBargeJ.png** · spec sheet: pages/vBargeJ.png · stands in: lido x2 (the overview's block labelled vBargeJ) · certainty: LIKELY

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a flat lagoon barge loaded with sacks of biscuit, casks of water and bread baskets, a pole and an oar; long axis running down to the left.
Footprint: 1 x 3 tiles, a diamond 64 x 32 px at 1:1. The hull alone, its length running from the upper right down to the lower left, its broadside the lower-right face, stern to bow (the spur included) reaching both sides of the frame; its keel sits on the diamond's two lower edges. No sea, water, ripples, reflection or shadow: the game draws the water.
Faces: the lower-left (WNW, lit), the lower-right (SSW, shaded).
Height: the hull and its masts reach 14 px above the diamond. The whole drawing at 1:1 is 64 x 46 px, 1.4 times as wide as it is tall: keep exactly that outline; drawn 4x it is 256 x 184.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: a gondola, motor boats.
```

## Batch 10: the crusaders' camp on the Lido

8 drawings, next priority. Deliver as **Venice_Art_10.zip**: the PNGs below, each named as given, at the zip's root.

### 10.1  vBannerBlue  (camp, 1 x 1 tiles)

Save as: **vBannerBlue.png** · spec sheet: pages/vBannerBlue.png · stands in: lido (the overview's block labelled vBannerBlue) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a tall pole with a blue pennant bearing a cross, a battalion's mark in the camp (no invented coats of arms).
Footprint: one tile, a diamond 32 x 16 px at 1:1. A pole whose foot stands at the diamond's centre, its top 64 px above its foot (the frame's top 8 px stay empty); no ground plate, at most a small base narrower than 3/4 of the tile (24 px). The import script scales it by that height.
Height: 64 px from its foot to its top, the pennant included; at most 32 px wide at 1:1. Drawn 4x: 256 px from its foot to its top, at most 128 px wide.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: heraldry we cannot source.
```

### 10.2  vBannerGreen  (camp, 1 x 1 tiles)

Save as: **vBannerGreen.png** · spec sheet: pages/vBannerGreen.png · stands in: lido (the overview's block labelled vBannerGreen) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a tall pole with a green pennant bearing a cross, a battalion's mark in the camp (no invented coats of arms).
Footprint: one tile, a diamond 32 x 16 px at 1:1. A pole whose foot stands at the diamond's centre, its top 64 px above its foot (the frame's top 8 px stay empty); no ground plate, at most a small base narrower than 3/4 of the tile (24 px). The import script scales it by that height.
Height: 64 px from its foot to its top, the pennant included; at most 32 px wide at 1:1. Drawn 4x: 256 px from its foot to its top, at most 128 px wide.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: heraldry we cannot source.
```

### 10.3  vBannerRed  (camp, 1 x 1 tiles)

Save as: **vBannerRed.png** · spec sheet: pages/vBannerRed.png · stands in: lido (the overview's block labelled vBannerRed) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a tall pole with a red pennant bearing a cross, a battalion's mark in the camp (no invented coats of arms).
Footprint: one tile, a diamond 32 x 16 px at 1:1. A pole whose foot stands at the diamond's centre, its top 64 px above its foot (the frame's top 8 px stay empty); no ground plate, at most a small base narrower than 3/4 of the tile (24 px). The import script scales it by that height.
Height: 64 px from its foot to its top, the pennant included; at most 32 px wide at 1:1. Drawn 4x: 256 px from its foot to its top, at most 128 px wide.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: heraldry we cannot source.
```

### 10.4  vCouncilAwning  (camp, 3 x 2 tiles)

Save as: **vCouncilAwning.png** · spec sheet: pages/vCouncilAwning.png · stands in: lido (the overview's block labelled vCouncilAwning) · certainty: ADAPTATION

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the council awning: a sailcloth awning on four poles over a trestle table, two benches, a chest; open on the SSW (lower-right) and WNW (lower-left) sides.
Footprint: 3 x 2 tiles, a diamond 80 x 40 px at 1:1, the lower-left side (WNW, lit) along 3 tiles, the lower-right side (SSW, shaded) along 2 tiles. Open below: its posts (or columns, or piers) stand on the diamond's four corners (left, front, right and back). Nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the posts' diamond.
Height: posts 18 px + roof 8 px = 26 px above the diamond. The whole drawing at 1:1 is 80 x 66 px, 1.2 times as wide as it is tall: keep exactly that outline; drawn 4x it is 320 x 264.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: a tent closed on all sides.
```

### 10.5  vLandingShed  (camp, 3 x 2 tiles)

Save as: **vLandingShed.png** · spec sheet: pages/vLandingShed.png · stands in: lido (the overview's block labelled vLandingShed) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a timber shed at the landing where the boats' biscuit is stacked: plank walls, a tiled roof, sacks at the door.
Footprint: 3 x 2 tiles, a diamond 80 x 40 px at 1:1. The lower-left face (WNW, lit) runs along 3 tiles, the lower-right face (SSW, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 18 px (about 1 storey) + roof 8 px = 26 px above the diamond. The whole drawing at 1:1 is 80 x 66 px, 1.2 times as wide as it is tall: keep exactly that outline; drawn 4x it is 320 x 264.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: stone warehouses.
```

### 10.6  vMarketBooth  (camp, 3 x 2 tiles)

Save as: **vMarketBooth.png** · spec sheet: pages/vMarketBooth.png · stands in: lido (the overview's block labelled vMarketBooth) · certainty: ADAPTATION

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: the Venetian bread market by the boats' jetty: a timber booth with an awning, sacks of grain, bread on boards, casks, a balance.
Footprint: 3 x 2 tiles, a diamond 80 x 40 px at 1:1, the lower-left side (WNW, lit) along 3 tiles, the lower-right side (SSW, shaded) along 2 tiles. Open below: its posts (or columns, or piers) stand on the diamond's four corners (left, front, right and back). Nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the posts' diamond.
Height: posts 18 px + roof 8 px = 26 px above the diamond. The whole drawing at 1:1 is 80 x 66 px, 1.2 times as wide as it is tall: keep exactly that outline; drawn 4x it is 320 x 264.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: modern stalls.
```

### 10.7  vPavilionA  (camp, 2 x 2 tiles)

Save as: **vPavilionA.png** · spec sheet: pages/vPavilionA.png · stands in: lido x3 (the overview's block labelled vPavilionA) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a great lord's pavilion: a round tent with a striped canvas wall, a conical roof and a pennant (plain colours and a red cross; no invented heraldry).
Footprint: 2 x 2 tiles, a diamond 64 x 32 px at 1:1. A ROUND tent standing on the circle inscribed in the diamond: its wall 45 px wide at 1:1 (the circle's width), its peak 44 px above the footprint's centre (the frame's top 16 px stay empty). Its lowest pixel is the wall's front foot: ropes and pegs, if any, inside the diamond and no lower than that foot. The import script scales it by its wall's width.
Height: 44 px from the footprint's centre to the peak, 55 px from the wall's front foot. Drawn 4x: the wall 181 px wide, 221 px from its front foot to the peak.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: modern marquees.
```

### 10.8  vPavilionB  (camp, 2 x 2 tiles)

Save as: **vPavilionB.png** · spec sheet: pages/vPavilionB.png · stands in: lido x2 (the overview's block labelled vPavilionB) · certainty: CONJECTURE

```text
Isometric pixel art at 2:1 (ground edges rise 1 px for every 2 px across, 26.57 degrees, NOT 30), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a second lord's pavilion: square, ridge-roofed, a scalloped valance, a pennant.
Footprint: 2 x 2 tiles, a diamond 64 x 32 px at 1:1. The lower-left face (WNW, lit) runs along 2 tiles, the lower-right face (SSW, shaded) along 2 tiles. The walls rise straight up from the diamond's edges; nothing below its two lower edges (no ground, shadow, plinth, steps or stair outside it).
The diamond's left and right corners are the drawing's left and right edges: eaves, a roof or an awning never stand out beyond them (what does is cut), and the height is measured over the walls' diamond.
Height: walls 16 px (lower than one storey) + roof 24 px = 40 px above the diamond. The whole drawing at 1:1 is 64 x 72 px, 1.1 times as tall as it is wide: keep exactly that outline; drawn 4x it is 256 x 288.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): roof #f06456 #975554 #f0ac8e; walls and stone #d8c99b #89947f #e6d7ab; timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: modern marquees.
```

## Batch 11: props: the well, the post, the stall, the tents, the far ships

8 drawings, next priority. Deliver as **Venice_Art_11.zip**: the PNGs below, each named as given, at the zip's root.

### 11.1  fountain_0  (prop)

Save as: **fountain_0.png** · spec sheet: pages/fountain_0.png · fitted into 15 x 15 at (2, 9) of its 18 x 26 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a VERA DA POZZO: a carved stone wellhead (often a reused Roman block) on a step, a bucket. Where: campi, the canons' yard, the Piazza, the monks' well.
Size: 15 x 15 px at 1:1, about as tall as it is wide; drawn 4x it is 60 x 60. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): walls and stone #d8c99b #89947f #e6d7ab; outlines in the inks.
Avoid: a fountain with a jet.
```

### 11.2  pole_0  (prop)

Save as: **pole_0.png** · spec sheet: pages/pole_0.png · fitted into 10 x 18 at (1, 33) of its 12 x 52 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a MOORING POST: a single timber pile with a rope ring. Where: the riva at the empty berths.
Size: 10 x 18 px at 1:1, 1.8 times as tall as it is wide; drawn 4x it is 40 x 72. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): timber #8e5b3b #5b5044 #c7a983; outlines in the inks.
Avoid: a lamp post.
```

### 11.3  stall_0  (prop)

Save as: **stall_0.png** · spec sheet: pages/stall_0.png · fitted into 34 x 25 at (1, 12) of its 36 x 40 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a timber market stall with a cloth awning, bread and fish on boards. Where: the Piazza, the Molo, the Lido market.
Size: 34 x 25 px at 1:1, 1.4 times as wide as it is tall; drawn 4x it is 136 x 100. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: modern umbrellas.
```

### 11.4  crate_0  (prop)

Save as: **crate_0.png** · spec sheet: pages/crate_0.png · fitted into 18 x 17 at (1, 1) of its 20 x 20 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: bales and a cask. Where: the squero, the landing.
Size: 18 x 17 px at 1:1, about as tall as it is wide; drawn 4x it is 72 x 68. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: a nailed modern crate.
```

### 11.5  tent_0  (prop)

Save as: **tent_0.png** · spec sheet: pages/tent_0.png · fitted into 38 x 26 at (1, 12) of its 40 x 40 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: CONJECTURE

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a pilgrim's ridge tent of plain canvas, a cross on the door flap. Where: the camp.
Size: 38 x 26 px at 1:1, 1.5 times as wide as it is tall; drawn 4x it is 152 x 104. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): cloth #d86843 #895849 #e6ae86; timber #8e5b3b #5b5044 #c7a983; outlines in the inks.
Avoid: invented heraldry.
```

### 11.6  tent_1  (prop)

Save as: **tent_1.png** · spec sheet: pages/tent_1.png · fitted into 38 x 28 at (1, 10) of its 40 x 40 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: CONJECTURE

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a soldier's round tent of striped canvas. Where: the camp.
Size: 38 x 28 px at 1:1, 1.4 times as wide as it is tall; drawn 4x it is 152 x 112. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): cloth #d86843 #895849 #e6ae86; timber #8e5b3b #5b5044 #c7a983; outlines in the inks.
Avoid: invented heraldry.
```

### 11.7  galley_0  (prop)

Save as: **galley_0.png** · spec sheet: pages/galley_0.png · fitted into 70 x 41 at (1, 12) of its 72 x 60 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a galley at anchor far out, oars raised (a small plain ship, PLAIN as the 3.x buildings). Where: far out on the water.
Size: 70 x 41 px at 1:1, 1.7 times as wide as it is tall; drawn 4x it is 280 x 164. The import script scales the whole drawing to fit that box, floating, its waterline at its bottom: drawn in other proportions it comes in smaller.
The ship alone, floating: no sea, water, ripples or reflection under or around it (the game draws the water).
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: square sails, carracks.
```

### 11.8  galley_1  (prop)

Save as: **galley_1.png** · spec sheet: pages/galley_1.png · fitted into 70 x 45 at (1, 8) of its 72 x 60 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a round ship at anchor far out, lateen yards lowered. Where: far out on the water.
Size: 70 x 45 px at 1:1, 1.6 times as wide as it is tall; drawn 4x it is 280 x 180. The import script scales the whole drawing to fit that box, floating, its waterline at its bottom: drawn in other proportions it comes in smaller.
The ship alone, floating: no sea, water, ripples or reflection under or around it (the game draws the water).
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): timber #8e5b3b #5b5044 #c7a983; cloth #d86843 #895849 #e6ae86; outlines in the inks.
Avoid: square sails, carracks.
```

## Batch 12: props: the trees, the vine, the scrub

6 drawings, next priority. Deliver as **Venice_Art_12.zip**: the PNGs below, each named as given, at the zip's root.

### 12.1  tree_0  (prop)

Save as: **tree_0.png** · spec sheet: pages/tree_0.png · fitted into 38 x 37 at (1, 21) of its 40 x 60 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a stone pine. Where: San Nicolo's garden.
Size: 38 x 37 px at 1:1, about as tall as it is wide; drawn 4x it is 152 x 148. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): foliage #205a57 #5c9c63 #b2c494; timber #8e5b3b #5b5044 #c7a983; outlines in the inks.
Avoid: palms, oaks.
```

### 12.2  tree_1  (prop)

Save as: **tree_1.png** · spec sheet: pages/tree_1.png · fitted into 24 x 56 at (9, 2) of its 40 x 60 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a portrait canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a poplar. Where: San Nicolo's garden.
Size: 24 x 56 px at 1:1, 2.3 times as tall as it is wide; drawn 4x it is 96 x 224. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): foliage #205a57 #5c9c63 #b2c494; timber #8e5b3b #5b5044 #c7a983; outlines in the inks.
Avoid: palms, oaks.
```

### 12.3  tree_2  (prop)

Save as: **tree_2.png** · spec sheet: pages/tree_2.png · fitted into 38 x 31 at (1, 27) of its 40 x 60 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a tamarisk. Where: San Nicolo's garden.
Size: 38 x 31 px at 1:1, 1.2 times as wide as it is tall; drawn 4x it is 152 x 124. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): foliage #205a57 #5c9c63 #b2c494; timber #8e5b3b #5b5044 #c7a983; outlines in the inks.
Avoid: palms, oaks.
```

### 12.4  vine_0  (prop)

Save as: **vine_0.png** · spec sheet: pages/vine_0.png · fitted into 24 x 13 at (1, 9) of its 26 x 24 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a landscape canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: a vine on a low trellis. Where: the monks' vines.
Size: 24 x 13 px at 1:1, 1.8 times as wide as it is tall; drawn 4x it is 96 x 52. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): foliage #205a57 #5c9c63 #b2c494; timber #8e5b3b #5b5044 #c7a983; outlines in the inks.
```

### 12.5  forestTree_0  (prop)

Save as: **forestTree_0.png** · spec sheet: pages/forestTree_0.png · fitted into 34 x 34 at (1, 20) of its 36 x 56 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: tamarisk scrub. Where: the thicket at the Lido's south end, the apron.
Size: 34 x 34 px at 1:1, about as tall as it is wide; drawn 4x it is 136 x 136. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): foliage #205a57 #5c9c63 #b2c494; timber #8e5b3b #5b5044 #c7a983; outlines in the inks.
```

### 12.6  forestTree_1  (prop)

Save as: **forestTree_1.png** · spec sheet: pages/forestTree_1.png · fitted into 34 x 36 at (1, 18) of its 36 x 56 frame (its room: the catalogue's `room`, the green box on its sheet) · certainty: LIKELY

```text
Pixel art seen from the game's isometric viewpoint (2:1, 26.57 degrees), one object alone on a transparent background, a square canvas, a clear margin of empty canvas on every side (nothing touches the canvas's edges).
What: tamarisk and reeds. Where: the thicket.
Size: 34 x 36 px at 1:1, about as tall as it is wide; drawn 4x it is 136 x 144. The import script scales the whole drawing to fit that box, standing on the ground at its bottom: drawn in other proportions it comes in smaller.
No ground patch and no shadow under it.
Light from the left. Outlines #0a5a5b, #063f43, #211b2b (never black). Hard pixel edges: no anti-aliasing, glow or drop shadow. Openings you see through are transparent, never white. No text, letters or signature. Venice, 1201-1202.
Colours (each ramp base, shade, light): foliage #205a57 #5c9c63 #b2c494; timber #8e5b3b #5b5044 #c7a983; outlines in the inks.
```
