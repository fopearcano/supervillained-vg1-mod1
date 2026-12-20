#!/bin/bash
# Refreshes the notes branch from this folder and (only with --push) publishes both branches. Run it from the repo root.
#   bash SV-Bowl/Run/sync-notes.sh           # prepares build/notes-wt (a worktree of origin/bowl-run-notes) with this folder copied in, commits it there, shows what would be pushed
#   bash SV-Bowl/Run/sync-notes.sh --push    # and pushes bowl-run-notes, then bowl-and-character (fast-forwards only)
# It never touches the game branch's files; the notes branch holds only SV-Bowl/Run (without reference-web-*).
set -euo pipefail
cd "$(dirname "$0")/../.."
git fetch origin bowl-run-notes bowl-and-character
rm -rf build/notes-wt; git worktree prune
git worktree add -q -B bowl-run-notes build/notes-wt origin/bowl-run-notes
mkdir -p build/notes-wt/SV-Bowl/Run
find build/notes-wt/SV-Bowl/Run -mindepth 1 -delete
(cd SV-Bowl/Run && for f in * ; do case "$f" in reference-web-*) ;; *) cp -a "$f" ../../build/notes-wt/SV-Bowl/Run/ ;; esac; done)
(cd build/notes-wt && git add -f -A SV-Bowl/Run && git -c user.name="${GIT_AUTHOR_NAME:-run-notes}" -c user.email="${GIT_AUTHOR_EMAIL:-run-notes@users.noreply.github.com}" commit -q -m "Run notes after prompt $(grep -m1 -o 'Last prompt completed | \*\*[0-9]*' SV-Bowl/Run/STATUS.md | grep -o '[0-9]*$')" || echo "notes: nothing new")
echo "game:  $(git rev-parse --short HEAD) vs origin/bowl-and-character $(git rev-parse --short origin/bowl-and-character)"
echo "notes: $(git -C build/notes-wt rev-parse --short HEAD) vs origin/bowl-run-notes $(git rev-parse --short origin/bowl-run-notes)"
if [ "${1:-}" = "--push" ]; then
  git -C build/notes-wt push origin bowl-run-notes
  git push origin bowl-and-character
fi
