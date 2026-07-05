# Git workflow & rollback

This repo uses two long-lived branches and version tags as safety checkpoints.

## Branches

- **`dev`** — active development. All work happens here.
- **`prod`** — last-known-good / stable. Only fast-forwarded from `dev` once
  something is tested and feels right.

`prod` is itself a rollback point: because only vetted work reaches it, it
always holds a build you were happy with.

## Everyday loop

```bash
# work on dev
git switch dev
# ...make changes...
git add -A
git commit -m "Describe the change"
git push origin dev
```

## Promoting dev → prod (a stable release)

Do this only after testing in `dev`. Tag first so the exact release is
recoverable, then move `prod` up to it.

```bash
git switch dev
git tag -a v0.2.0 -m "v0.2.0 — <what changed>"   # bump the number each release
git switch prod
git merge --ff-only dev        # prod now points at the tested dev state
git push origin prod --follow-tags
git switch dev                 # go back to working on dev
```

Tags (`v0.1.0`, `v0.2.0`, …) are immutable checkpoints. `v0.1.0` marks the
first pushed build.

## Rollback methods

Pick based on how bad the situation is.

### A. "This last commit/feature doesn't feel right" — safe undo (keeps history)

`revert` creates a new commit that undoes the bad one. Nothing is lost, safe to
push even if others have pulled.

```bash
git switch dev
git revert <bad_commit_hash>      # or: git revert HEAD  for the latest commit
git push origin dev
```

Revert a range (e.g. the last 3 commits):
```bash
git revert --no-commit HEAD~3..HEAD
git commit -m "Roll back last 3 commits (felt wrong)"
```

### B. "dev is a mess, throw it away and match the last stable" — hard reset

Discards all dev commits since the last stable `prod` (or a tag). **Destructive:
uncommitted and unpushed work is lost.**

```bash
git switch dev
git reset --hard prod             # or:  git reset --hard v0.1.0
git push origin dev --force-with-lease
```

`--force-with-lease` (not plain `--force`) refuses to clobber remote work you
haven't seen — safer.

### C. "Just let me look at an old version without changing anything"

```bash
git switch --detach v0.1.0        # inspect / run the old build
git switch dev                    # return, no changes made
```

### D. Recover something you thought you lost

`reset --hard` and bad rebases are recoverable for ~90 days via the reflog:

```bash
git reflog                        # find the hash you were at before the mistake
git reset --hard <that_hash>
```

## Quick reference

| Situation | Command |
|---|---|
| Undo latest commit, safely | `git revert HEAD && git push origin dev` |
| Reset dev to last stable | `git reset --hard prod && git push origin dev --force-with-lease` |
| Reset dev to a tagged release | `git reset --hard v0.1.0 && git push origin dev --force-with-lease` |
| Peek at an old build | `git switch --detach v0.1.0` (then `git switch dev`) |
| Find a lost commit | `git reflog` |
| Cut a new stable release | tag on dev, `git switch prod && git merge --ff-only dev` |
