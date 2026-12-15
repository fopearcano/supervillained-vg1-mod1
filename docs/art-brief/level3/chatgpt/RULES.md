# The rules for every drawing (level 3, Venice 1201-1202)

1. **Pixel art, isometric at 2:1.** A tile is a diamond 32 px wide and 16 px tall at the game's size
   (1:1): its edges rise 1 px for every 2 px across (26.57 degrees). Not true isometric (30 degrees):
   at 30 degrees a drawing does not sit on its tiles.
2. **A building stands on a footprint** of a x b tiles: a diamond 16(a+b) px wide and 8(a+b) px tall at
   1:1. Its walls rise straight up from the diamond; you see two faces, the lower-left one and the
   lower-right one. **Nothing is drawn below the diamond's two lower edges**: no ground, no shadow, no
   plinth, steps or stair outside it (a door step or an outside stair stands inside the diamond).
   A **ship** is the hull alone, from one side of the frame to the other, its keel on the two lower
   edges, with no water under it (the game draws the water). A **banner** is a pole whose foot stands at
   the tile's centre. A **round tent** stands on the circle inscribed in its diamond.
3. **The height** above the diamond is given for each drawing (walls + roof). A storey is about 18 px, a
   roof about 12 px. **Never taller**: the whole drawing keeps the outline the worklist gives (its width
   and height at 1:1).
4. **Light from the left**: the lower-left face is lit, the lower-right face shaded. The worklist names
   each face's compass direction (the Lido's map is turned, so there they are WNW and SSW). Some
   descriptions use the map's axes: the **+j face** is the lower-left (lit) one, the **+i face** the
   lower-right (shaded) one; **along i** runs down to the right on screen, **along j** down to the left.
5. **Outlines** in the three inks #0a5a5b, #063f43, #211b2b, never black.
6. **Hard pixel edges**: every pixel opaque or transparent. No anti-aliasing, soft edges, drop shadows,
   glow or gradients.
7. **A transparent background** (a PNG with alpha). Openings you see through (arches, belfries, the gap
   between a sail and its mast, a gate's arch) are transparent too, not white. The one exception is the
   lagoon backdrop, opaque all over.
8. **Colours**: the VIBRANT ramps below (every spec sheet shows them; ignore the sheets' "current bank"
   teal ramps, they are for reference only).
   - roof #f06456 #975554 #f0ac8e
   - wall and stone #d8c99b #89947f #e6d7ab
   - floor and dock (timber) #8e5b3b #5b5044 #c7a983
   - cloth and carpet #d86843 #895849 #e6ae86
   - sand and path #d2b06d #858463 #e3cc98
   - water #168fa8 #107087 #94bfb1; deep water #107087 #0c566c #168fa8
   - grass #5c9c63 #3c785d #b2c494; foliage #205a57 #5c9c63 #b2c494; flowers #f06456 #9cb7b4 #f0e1b7
9. **The time is 1201-1202**: brick, timber, curved roof tiles (coppi); little marble outside San Marco;
   the Doge's palace is Ziani's, not the Gothic one; San Marco's domes are low and of brick. Never: the
   clock tower, the Library, the Procuratie Nuove, the Bridge of Sighs, the bronze horses (they arrive
   after 1204), the Molo's two columns, Gothic tracery, anything Renaissance. Each drawing's "Avoid"
   lists more.
10. **Certainty**: each drawing says how much is known (KNOWN: a source says so; LIKELY: inferred;
    CONJECTURE: a reasoned guess; ADAPTATION: made for the game). Draw a conjecture plainly: no invented
    coats of arms, inscriptions or text of any kind.
11. **Scale**: the characters are drawn about ten times the buildings' scale on purpose (the dog is
    30 px tall, a man 93 px, a storey 18 px). Draw each building at its own scale: do not make doors or
    storeys big enough for the characters.
12. **Big, simple shapes.** In the game the drawings are small (a shed is 48 px wide, San Marco 192 px).
    Draw at 4x (each art pixel a 4 x 4 block) or larger: the import script reduces it.

## What the import script does with a drawing

- **It fixes, so you need not**: the canvas size and the cropping; the exact pixel grid and the number
  of colours; a plain white or painted checkerboard background (real transparency is better); a corner
  up to 4 px off at 1:1; a building up to 15 % lower than asked.
- **It holds back, for a redraw**: another angle (30 degrees); a ground plate or a shadow under a
  building; another footprint; more than 3 % too tall; more than 15 % too low; a ship drawn on water or
  turned the other way.
- **It refuses**: a file that is not an image, a name that is not in the worklist, a drawing on a busy
  background (a scene, a floor, a sky).
