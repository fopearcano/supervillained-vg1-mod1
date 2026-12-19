# SV-Bowl/Run notes (a copy of the untracked local run folder)

Branch `bowl-run-notes` holds only this folder, as of the end of prompt 02 (game commits `5314f6a` and `2126c77` on `bowl-and-character`).
Restore it in a checkout of `bowl-and-character`:

    git fetch origin bowl-run-notes
    git checkout origin/bowl-run-notes -- SV-Bowl/Run
    git reset -q SV-Bowl/Run                      # unstage it: the folder stays untracked, never committed there
    echo 'SV-Bowl/Run/' >> .git/info/exclude      # keep it out of git status

Left out: `reference-web-63faa6f/` (117 MB, the playable web build of the untouched tree; rebuild with `npm run build` on commit 63faa6f
in a worktree: `git worktree add --detach <dir> 63faa6f`). Update this branch only by copying the folder again; it is notes, not the game.
