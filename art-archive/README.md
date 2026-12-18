# Art archive

Art the game no longer ships: it only uses the latest delivery (see `ASSETS.md`).
Kept here for reference, outside the Godot project's art (`godot/art/`; `public/` and `assets/` until the switch-over
to Godot, port phase 18), so it is never imported or exported. The paths the entries below give under `public/` are
`godot/art/` now (`public/sprites/cast/` is `godot/art/sprites/cast/`).

- `sprites-old/` — the original procedural art (drawn by `src/assets/placeholders/`), frozen as
  sheets in the game's layout before sprite updates 1 and 2 replaced it; `runIcon.png` is the old
  RUN chevrons.
- `sprites-update-1/` — sprite update 1's Zampanò (new run rows over the old art, and his first
  tired pose), replaced by sprite update 2; and update 1's Sbrimbrulòn (`sbrimbrulon.png`, 5
  animations), replaced by the Sbrimbrulòn normal animations.
- `sprites-update-2/` — sprite update 2's plain Zampanò and knight (`zampano.png`,
  `zampanoKnight.png`: 10 animations of 4 frames, and their `-tired.png`), replaced by the Zampanò
  animation integration and the armoured Zampanò animations (8-frame cycles and the seated idle).
  The rag cross (`zampanoCross.png`, `zampanoCross-tired.png`, update 2) is archived here too: in
  the dream Zampanò wears the armour from 2.1, and the costume key points at the knight's sheet.
- `directions-before-8way/` — the four-view sheets of plain and armoured Zampanò and Sbrimbrulòn
  (`zampano`, `zampanoKnight`, `sbrimbrulon`, `sbrimbrulonKnight`, each with its `-tired.png`),
  whose NE/SE rows repeated E and NW/SW repeated W; replaced by the 8-directions update, which
  keeps their N, E, S and W frames pixel for pixel. Watson's four-view sheets (`watson`,
  `watsonKnight`, each with its `-tired.png`) joined them when the Vibrant art and 8 directions
  pack (`zips/Supervillained_Mod1_Vibrant_Art_and_8_Directions.zip`) drew his four diagonals.
- `sprites-update-1-cast/` — update 1's Bagnaskiz (`bagnaskiz.png`, 5 animations, four views),
  Jack, Watson and Confusione, replaced by the Bagnaskiz 8-directions delivery and the pixel cast.
- `pixel-cast-replaced/` — the pixel cast's Jack, Watson, Santina and Confusione (160 × 1600:
  idle 2, walk 4, run 4, bark 2, hurt 2), replaced by their animation deliveries (the twelve
  actions, plain and armoured); and its Professor (`professor.png`, a 40 × 40 figure, with his
  24 × 24 `professorFace.png`), replaced by his eight-direction delivery (`Barbero_8_Directions_3x.zip`:
  a man three times the dog's height) and the face cut from it. Then the pixel cast's twelve
  humans with native deliveries (`bishop`, `cook`, `greek`, `householdWoman`, `envoy`, `venetian`,
  `sailmaker`, `knight`, `prince`, `pilgrim`, `clerk`, `fulk`), replaced by their 120 px
  animations (the `*_Native_120px_Animations*.zip` in `zips/`, packed into
  `public/sprites/cast/`), and its Doge (`doge.png`), replaced by the Blind Doge's 40 px
  animations (`Blind_Doge_Dandolo_Native_40px_Animations.zip`, `public/sprites/blind-doge/`).
- `environment-gates-before-vibrant-pack/` — both environment banks' 15 zone atlases
  (`environment-ink/`, `environment-ink-vibrant/`) as they were before the Vibrant art and 8
  directions pack repainted their city gate and garden wicket frames (the rest of each atlas is
  unchanged; the pack's terrain atlases, `*-terrain.png`, are new and replace nothing).
- `venice-before-first-delivery/` — both environment banks' level 3 atlases (`ch03_venice.png`,
  `ch03_venice-terrain.png`) as they were before the first ChatGPT delivery of the Venice art brief
  (`zips/Venice_Art_Complete.zip`, 83 drawings) replaced their props (the fountain, pole, stall,
  crate, tents, galleys, trees, vine and forest trees) and the lagoon backdrop. Its buildings,
  ships and the knight's kit pieces replace no drawing (they were plain labelled blocks and code-drawn
  kit pieces), so nothing else is kept.
- `branding/` — `app-icon.png`, the first 1024 × 1024 app icon (the blue shape on white),
  replaced by the owner's purple logo (`branding/app-icon-source.png`, see `ASSETS.md`).
- `music-originals/` — the nine music tracks as uploaded (`assets/music/originals/` until the switch-over): the game
  ships their re-encoded copies (MP3 VBR, about 130 kbit/s) in `godot/art/music/` (same file names; `ASSETS.md`).
- `title/` — the title's portrait sources: `Zampano-Samemala-1.gif` to `-4.gif` (the owner's animated portraits; `-4`
  the one the title plays), `Zampano-Samemala-4.webp` (that GIF as a lossless animated WebP: same 110 frames and
  delays; the TypeScript game played it, Godot cannot decode it: its frames are committed in `godot/art/title/frames/`,
  made by `python3 -I scripts/art/title_frames.py`, which reads it from here) and `Retro-16-Bit Ivory Dog
  Sprite-3-4-front.png` (the first still portrait, no longer used). Until the switch-over in
  `assets/starting-page-images/`.
- `reference/main-characters-id-images/` — the main characters' identity pictures (Zampanò, Sbrimbrulòn, Bagnaskiz,
  plain and armoured, front and rear): references for the artists, never shipped (`assets/main-characters-id-images/`
  until the switch-over; six names hold a combining accent).
- `tools/` — the legacy code-art generators (`paint_character_completion.py`, `paint_terrain_art.py`,
  `draw_world_art.py`, `export_gate_art.py`), frozen since art comes from ChatGPT through the importer
  (`DECISIONS.md`, "Art from ChatGPT, maps by Claude"); moved out of `scripts/` at the switch-over. They are not run:
  their paths (`public/`, the repository's root as their parent folder) are those of the TypeScript game.
