# Venice art with ChatGPT: start here

The game's level 3 (Venice, 1201-1202) shows its buildings as plain labelled blocks until their drawings
arrive. This kit asks ChatGPT for 83 drawings in 12 batches; each batch comes back as a zip
you put on GitHub, and Claude Code brings it into the game.

## Once

1. Unzip this kit on your PC.

## Each batch

2. In ChatGPT, start a **new chat**. Attach `Venice_Art_Kit.zip` and the two images in `attach/`
   (`style-game.png`, `style-props.png`). From batch 2 on, also attach two or three of the drawings
   you approved, the closest in kind to this batch (houses for houses, ships for ships), as the style
   to match. Paste `PROMPT.txt`, with its last line set to the batch's number. Send.
3. ChatGPT draws the batch and gives back `Venice_Art_NN.zip` (or two halves, `Venice_Art_NN_a.zip`
   and `Venice_Art_NN_b.zip`). If it stops after an image, write `next`. If it cannot make the zip, it
   gives you each image's name: save each image under that name (for example `vl1x2b.png`), select
   them all, and make the zip yourself (Windows 11: right click, **Compress to ZIP file**), named as
   WORKLIST.md says. Check its size (right click, Properties): over 24 MB, make two zips instead,
   `Venice_Art_NN_a.zip` and `Venice_Art_NN_b.zip`, each with about half the images. If ChatGPT
   cannot open the kit's zip at all, attach `RULES.md` and `WORKLIST.md` instead of it.
4. On GitHub, open https://github.com/fopearcano/supervillained-vg1-mod1/tree/claude/gifted-lovelace-ftvgq0/zips
   (or open the repository, click the branch button at the top left, which shows the default branch
   `claude/relaxed-wright-e0mdk7`, pick `claude/gifted-lovelace-ftvgq0`, then open the `zips/` folder). There,
   **Add file > Upload files** and drop the zip (both halves, if it was split). Before **Commit
   changes**, check that the box reads **Commit directly to the `claude/gifted-lovelace-ftvgq0` branch**, then
   **Commit changes**. The browser takes files up to 25 MB.
5. In Claude Code, write: `Import zips/Venice_Art_NN.zip from the branch claude/gifted-lovelace-ftvgq0` (a split batch:
   `Import zips/Venice_Art_NN_a.zip and zips/Venice_Art_NN_b.zip from the branch claude/gifted-lovelace-ftvgq0`).
   Claude runs the importer's dry run, imports what passes, tells you which drawings were held back,
   with the sentence to paste to ChatGPT for each, and shows you the game with the new art.
6. For a drawing held back: paste its sentence into **that batch's chat**. ChatGPT redraws it under the
   same name and zips the redraws as `Venice_Art_NN_redo1.zip` (the next time `_redo2`, and so on; if it
   cannot, make that zip yourself as in step 3). Upload it as in step 4 and import it as in step 5
   (`Import zips/Venice_Art_NN_redo1.zip from the branch claude/gifted-lovelace-ftvgq0`). The zips already uploaded stay as
   they were delivered: never upload a redraw under a batch's first name.

Batch 1 is a test of three drawings (a shed, a house and San Marco): see them in the game before
going on. Batches 1-7 are the first priority, 8-12 the next. Any drawing can be skipped:
what is not delivered keeps its block. Props and the knight's kit are never held back by the import
script: look at them in the game.

## What is in the kit

- `PROMPT.txt`: the job, to paste into ChatGPT.
- `RULES.md`: the rules every drawing follows.
- `WORKLIST.md`: the batches, each drawing's file name and its image prompt.
- `pages/`: one spec sheet per drawing.
- `overview/`: the three stages as they are now, every building a block labelled with its name.
- `style/`: the game today, without its HUD (the top band of text and bars cut off); `attach/`: the
  two style images to attach to every chat.
