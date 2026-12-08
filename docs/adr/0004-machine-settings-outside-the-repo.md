# 0004: Keep Machine settings outside the repo, with a tracked Option catalogue

- Status: Accepted
- Date: 2026-12-08

## Context
Per-machine behaviour was decided inside tracked files: `.profile` matched hostnames
(OzSTAR's `farnarkle*`, `john*`, `bryan*`; Swinburne's `g2`, `sstar*`) to set the batch
queue, CUDA and conda location, and conda could only be enabled by editing a tracked
`GBP_USE_CONDA=false`. The repo is public, every new machine meant a commit, and
machine-specific content kept creeping into tracked files.

ADR 0003 already provides untracked Local additions (`*.local`), but they run last, after
`.profile` has used any setting they might want to change.

## Decision
- A tracked catalogue, `packages/bash/.gbpenv-config` (installed as
  `${GBP_HOME}/.gbpenv-config`), lists every Option with a comment and a default written
  so an earlier value wins (`: ${GBP_USE_CONDA:=false}`).
- Machine settings live in the untracked `${GBP_HOME}/.gbpenv-config.local`. `.profile`
  sources it first, straight after finding `GBP_HOME`, then the catalogue. So a value in
  that file wins, then a value inherited from the environment, then the default.
- `*.local` files remain for Local additions and still run last.
- Hostname matching is removed from tracked files. What it set becomes Options
  (`GBP_QUEUE_TYPE`, `GBP_USE_CONDA`, `GBP_CONDA_PATH`); `GBP_CUDA_ENABLED` and
  `GBP_HOSTNAME` were never read, so they go. `GBP_CONDA_PATH` defaults to an
  `anaconda3` environment module's `$EBROOTANACONDA3`, which covers OzSTAR.
  OS detection (`GBP_OS`) stays, since it is not per machine.
- Paths gbpEnv installs or owns use `${GBP_HOME}`; `$HOME`/`~` only where the tool
  itself fixes the location (ssh, luarocks' tree, the files tmux and vim look for).
- Existing installs are brought up to date by a `migrate` Makefile target of
  repeatable Migrations, run by `init` and `update`.
- A test fails when `packages/` holds untracked files or empty directories, the trace
  left when a tool writes machine content through a folded Stow link into the repo.

The names avoid `.gbpenv` / `.gbpenv.local`: on case-insensitive filesystems (macOS)
`.gbpenv` is the same name as the repo directory `.gbpEnv`.

## Consequences
- Positive:
  - Adding or changing a machine needs no commit, and no hostnames are published.
  - Every Option and its default is discoverable in one file.
  - Options are set before anything reads them.
- Negative:
  - A fresh install on a cluster needs its Machine settings written by hand.
  - Two kinds of untracked file (`.gbpenv-config.local` and `*.local`) to tell apart.

## Alternatives Considered
- Options in `~/.profile.local`: runs too late for `.profile` to use them.
- Keep the hostname table: convenient on fresh cluster installs, but publishes hostnames
  and needs a commit per machine.
- A fully commented copy of the catalogue created on install: goes stale as Options change.

## References
- ADR 0003 (Environment file, Local additions)
- `GLOSSARY.md` (Option, Machine settings, Local addition, Migration)
