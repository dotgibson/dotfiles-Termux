# CLAUDE.md — dotfiles-Termux

Project memory for Claude Code, auto-loaded every session. The rules every dotgibson repo
shares are vendored from Core and pulled in here:

@core/CLAUDE.fleet.md

This file says only what is true of this repo.

## What this repo is

The **OS-native layer for Termux**, the terminal app for Android, community tier. Terminal only.
Packages come from `pkg`, Termux's front end to apt.

## The rules that bite

- **Programs built for ordinary Linux do not run.** Android has its own C library, so `mise`
  runtimes, Mason's downloads and Core's pinned tool list are all out. Everything comes from
  `pkg`, or is a script.
- **There is no `/usr`, `/bin` or `/tmp`.** Files live under `$PREFIX`, temporary ones in
  `$TMPDIR`. `#!/usr/bin/env` works only because Termux's `login` preloads a library that
  rewrites it, so start anything new through `login`.
- **No root, no sudo.** apt refuses to run as root. No verb in `os/termux.capabilities` has sudo.
- **Never upgrade part of it.** Termux is rolling with one version of each library.
- **No scheduler.** Android stops background programs, so the maintenance job is run by hand.
- **No colour is typed here.** `bootstrap.sh` reads Core's generated Alacritty palette.
- Linux runners test only the links. `test/full-install.sh` in `termux.yml` is the real test, and
  it still has no screen, no Android permissions and no phone.

## Where things are

- `bootstrap.sh`, `install/packages.txt`, `os/`, `zsh/`: as in every OS repo
- `test/`: `check-links.sh`, `check-packages.sh`, and `full-install.sh` (throwaway images only)
- `core/`: vendored Core (read-only here)
