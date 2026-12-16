# 0009: CI on GitHub Actions, with Dependabot moving the Pins

- Status: Accepted
- Date: 2026-12-16

## Context
After the Travis/Codecov setup was removed, the tests ran only locally: the macOS suite
before a PR, and `tests-linux` (Docker) when a change might affect Linux. A suite that
depends on someone remembering to run it lets breakage through. Bringing OzSTAR up to date
found several bugs nobody had seen:
- zsh 5.8 recursing in the prompt, which the Rocky 9 container reproduces
- a Stow lookup that failed with old versions of make
- a tmux minimum version set too low

The Pins (the Zsh and tmux plugins, assert.sh and the Editor) moved only when someone ran
`zsh-plugins-update` or `tmux-plugins-update`. gbpEnv deploys nothing: each machine pulls
it with `gbpenv update`.

## Decision
GitHub Actions runs the suite on every PR and push to `master` (`.github/workflows/ci.yml`):
- **Linux:** a from-scratch install in the Ubuntu 24.04 and Rocky 9 containers that
  `tests-linux` uses.
- **macOS:** a from-scratch install into the runner's home directory, using Homebrew.

These jobs are required checks on `master`. On a PR or push:
- The Editor's plugins, tools and parsers come from a cache, which goes cold whenever the
  Editor's lockfile or `init.lua` changes.
- The release builds' checksums are downloaded (`GBPENV_SKIP_CHECKSUMS`) only when
  `3rd_Party/Makefile` changes.

Once a month, and on demand, `monthly.yml` runs everything cold:
- CI with no cache, every Core Dependency installed and every check
- `tests-linux-deps`

The "delivery" is Dependabot (`.github/dependabot.yml`). Once a month it opens one PR moving
the submodules' Pins and one moving the Actions' pins, and CI tests each before it's merged.
The `make` targets remain for moving a Pin by hand. Release builds' versions are still moved
by hand, followed by `make checksums`.

Since the security audit:
- The workflows have read-only permissions and use no secrets.
- Each Action is pinned by commit SHA.
- They run on `pull_request`, never `pull_request_target`.

Submodule URLs use https, which CI and Dependabot can fetch without a key. The git Package
pushes to GitHub over ssh (`pushInsteadOf`).

`test_nvim.sh` checks the Editor's cold start in full:
- every plugin at its locked revision, every Mason tool and every parser, with no errors
- the language servers attach and the Agents' plugins load
- the Lua passes stylua

So the Editor's fork carries no CI of its own: its `stylua.yml` is upstream's, which runs
only upstream, and no longer differs from it.

## Consequences
- Positive:
  - Every change is tested on both platforms before it reaches `master`, including PRs
    opened by an Agent.
  - Pins move monthly, each move tested, with no manual step but the merge.
  - The Editor fork stays closer to upstream, so merging from upstream conflicts less.
- Negative:
  - Merges wait for CI. The macOS job takes several minutes, longer when it starts cold.
  - Runners aren't real machines. Clusters (old glibc, old zsh, no root) are approximated
    by Rocky 9, and only partly.
  - Pushing to any GitHub https remote now uses ssh, so it needs a key.

## Alternatives Considered
- CI only, no Dependabot: the Pins would keep moving only when someone remembers.
- Tagged releases: nothing consumes them, since machines follow `master`.
- A cold Editor start on every PR: minutes per run for little gain. The cache goes cold
  whenever the Editor's lockfile or `init.lua` changes, and the monthly run is always cold.
- Keeping the stylua check in the fork: it made the fork's copy of upstream's workflow
  differ, a conflict at every merge from upstream, and checks nothing that `test_nvim.sh`
  doesn't.

## References
- `.github/workflows/ci.yml`, `.github/workflows/monthly.yml`, `.github/dependabot.yml`
- ADR 0005, ADR 0007 (the Pins), ADR 0008 (the Editor)
