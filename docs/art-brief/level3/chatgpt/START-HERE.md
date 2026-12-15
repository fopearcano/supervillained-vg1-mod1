# Venice art with ChatGPT: start here

The game's level 3 (Venice, 1201-1202) shows its buildings as plain labelled blocks until their drawings
arrive. This kit asks ChatGPT for 85 drawings in 12 batches; each batch comes back as a zip
you put on GitHub, and Claude Code brings it into the game.

## Once

1. Unzip this kit on your PC.

## Each batch

2. In ChatGPT, start a **new chat**. Attach `Venice_Art_Kit.zip` and the two images in `attach/`
   (`style-game.png`, `style-props.png`). From batch 2 on, also attach the drawings you approved, as
   the style to match. Paste `PROMPT.txt`, with its last line set to the batch's number. Send.
3. ChatGPT draws the batch and gives back `Venice_Art_NN.zip`. If it stops after an image, write
   `next`. If it cannot make the zip, it gives you each image's name: save each image under that name
   (for example `vl1x2b.png`), select them all, and make the zip yourself (right click, Send to,
   Compressed (zipped) folder), named as WORKLIST.md says. If it cannot open the kit's zip at all,
   attach `RULES.md` and `WORKLIST.md` instead of it.
4. On GitHub, open the repository on the branch `claude/gifted-lovelace-ftvgq0`, go into the `zips/` folder,
   **Add file > Upload files**, drop the zip, choose **Commit directly to the `claude/gifted-lovelace-ftvgq0`
   branch** and **Commit changes**. The browser takes files up to 25 MB.
5. In Claude Code, write: `Import zips/Venice_Art_NN.zip`. Claude runs the importer's dry run, imports
   what passes, and tells you which drawings were held back, with the sentence to paste to ChatGPT for
   each, and shows you the game with the new art.

Batch 1 is a test of three drawings (a shed, a house and San Marco): see them in the game before
going on. Batches 1-7 are the first priority, 8-12 the next. Any drawing can be skipped:
what is not delivered keeps its block.

## What is in the kit

- `PROMPT.txt`: the job, to paste into ChatGPT.
- `RULES.md`: the rules every drawing follows.
- `WORKLIST.md`: the batches, each drawing's file name and its image prompt.
- `pages/`: one spec sheet per drawing.
- `overview/`: the three stages as they are now, every building a block labelled with its name.
- `style/`: the game today; `attach/`: the two style images to attach to every chat.
