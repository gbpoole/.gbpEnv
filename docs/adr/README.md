---
title: Decisions
nav_order: 7
nav_exclude: false
---

# Architecture Decision Records

This directory stores Architecture Decision Records (ADRs): short documents
that capture important technical decisions and their tradeoffs.

## When to add an ADR
- A change affects architecture, deployment, security posture, or long-term maintenance.
- A decision has meaningful alternatives or tradeoffs worth recording.
- You want future contributors to understand why a choice was made.

## File naming
- Use a zero-padded number and slug: `NNNN-short-title.md`
- Example: `0001-shell-plugin-loading-order.md`

## Process
1. Copy `0000-template.md` to the next number.
2. Fill in context, decision, and consequences.
3. Set status to `Accepted` once implemented.
4. If replaced, mark old ADR as `Superseded by NNNN`.

## Index
- [0000-template](0000-template.md) - ADR template
- [0001-session-and-decision-records](0001-session-and-decision-records.md) - Adopt session handoff file and ADR workflow
- [0002-rename-handoff-file](0002-rename-handoff-file.md) - Rename `AGENT.md` to `HANDOFF.md`
- [0003-split-startup-into-environment-and-interactive-files](0003-split-startup-into-environment-and-interactive-files.md) - Split shell startup into Environment and Interactive files
- [0004-machine-settings-outside-the-repo](0004-machine-settings-outside-the-repo.md) - Keep Machine settings outside the repo, with a tracked Option catalogue
- [0005-zsh-plugins-as-submodules](0005-zsh-plugins-as-submodules.md) - Install Zsh plugins as git submodules, not with antidote
- [0006-dependencies-in-tiers](0006-dependencies-in-tiers.md) - Dependencies in tiers, with the Core ones installed by gbpEnv
- [0007-tmux-plugins-as-submodules](0007-tmux-plugins-as-submodules.md) - Pin tmux plugins as git submodules, not with tpm
- [0008-editor-manages-itself](0008-editor-manages-itself.md) - The Editor manages its own plugins with vim.pack, on Neovim 0.13
- [0009-ci-on-github-actions](0009-ci-on-github-actions.md) - CI on GitHub Actions, with Dependabot moving the Pins
