# SV-Bowl/Run notes (a copy of the untracked local run folder)

Branch `bowl-run-notes` holds only this folder (notes, never the game). Game commits live on `bowl-and-character`.
The list of commits and where this copy ends is `STATUS.md` ("Last good revision").

## Start of every batch session (a fresh container): do these in order

    # 0. A fresh clone can be BEHIND the remote branch (the clone is made before the last push): bring it up to date, no rewrite.
    git fetch origin bowl-and-character
    git merge --ff-only origin/bowl-and-character          # if this refuses, STOP and report: the local branch has its own commits
    git log --oneline -4                                   # HEAD must be the SHA STATUS.md names as "Last good revision"
    git status --short --branch                            # and the worktree clean (SV-Bowl/Run is excluded below)

    # 1. The run folder (untracked, excluded):
    git fetch origin bowl-run-notes
    git checkout origin/bowl-run-notes -- SV-Bowl/Run
    git reset -q SV-Bowl/Run                               # unstage it: the folder stays untracked, never committed there
    grep -q 'SV-Bowl/Run/' .git/info/exclude || echo 'SV-Bowl/Run/' >> .git/info/exclude

    # 2. Toolchain and an isolated profile:
    npm install && flock build/godot.lock npm run prepare  # fresh clone: the class_name globals come from the import
    export XDG_DATA_HOME=$PWD/build/xdg-pNN; mkdir -p $XDG_DATA_HOME/godot
    ln -sfn /root/.local/share/godot/export_templates $XDG_DATA_HOME/godot/export_templates

If HEAD is not the SHA in STATUS.md, or the notes branch is older than STATUS.md's last prompt, say so and stop: a batch built on
a stale checkout repeats finished work. (Session 03 started on `b11d17f` with `2126c77` already pushed; step 0 is the fix.)

Left out of the branch: `reference-web-63faa6f/` (117 MB, the playable web build of the untouched tree; rebuild with `npm run build`
on commit 63faa6f in a worktree: `git worktree add --detach <dir> 63faa6f`).

## Keeping the branches current (the owner, or a session the owner asks)

`bash SV-Bowl/Run/sync-notes.sh` does both steps below (prepares the notes commit in `build/notes-wt` and shows what would be pushed); `--push` publishes
the notes branch and `bowl-and-character`. A session runs it only when the owner asks.

- Game: `git push origin bowl-and-character` (a fast-forward of the commits STATUS.md lists).
- Notes: copy this folder (without `reference-web-*`) onto a worktree of `bowl-run-notes` and commit it there (`git worktree add
  build/notes-wt bowl-run-notes`, copy the folder in without `reference-web-*`, commit, push). It
  is notes, not the game; it never goes to `bowl-and-character`.
