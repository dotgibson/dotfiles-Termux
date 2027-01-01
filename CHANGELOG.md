# Changelog

All notable changes to **dotfiles-Termux** are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

This covers the Termux layer only. The version of Core it carries is in
[`core.lock`](core.lock), and changes to Core are in dotfiles-core's own changelog.

## [Unreleased]

### Added

- **The Termux layer.** `./bootstrap.sh` installs the tools from Termux's own packages, links
  the shared configuration, makes zsh the login shell, and gives the app the fleet's font and
  colours. No root, and nothing outside the app.
