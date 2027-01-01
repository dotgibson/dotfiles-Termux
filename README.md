<!-- Back to top link -->
<a id="readme-top"></a>

<!-- Project Shields -->
<div align="center"><nobr>

[![dotgibson][dotgibson-shield]][dotgibson-url]<!--
-->[![CI][ci-shield]][ci-url]<!--
-->![Last Commit][lastcommit-shield]<!--
-->[![Contributors][contributors-shield]][contributors-url]<!--
-->[![Forks][forks-shield]][forks-url]<!--
-->[![Stargazers][stars-shield]][stars-url]<!--
-->[![Issues][issues-shield]][issues-url]<!--
-->[![MIT License][license-shield]][license-url]

</nobr></div>

# dotfiles-Termux

The Android layer of [dotgibson](https://github.com/dotgibson): the same zsh, tmux, Neovim,
prompt and shortcuts as every other machine, in [Termux](https://termux.dev), the terminal app
for Android phones, tablets and Chromebooks. It needs no root.

> **Community-maintained.** It gets every shared update and is tested on each change, but it is
> not used daily by the author.

Tested in Termux's own image on ARM and Intel. It has **not** been tried on a real phone yet.

## Getting Started

Install Termux from [F-Droid](https://f-droid.org/packages/com.termux/) or
[GitHub](https://github.com/termux/termux-app/releases). The one in the Play Store is a cut-down
version. Then, in Termux:

```sh
pkg upgrade
pkg install git
git clone https://github.com/dotgibson/dotfiles-Termux ~/dotfiles-Termux
cd ~/dotfiles-Termux
./bootstrap.sh
```

It upgrades Termux, installs the packages, links the configuration, makes zsh your login shell
and gives the app a font with icons and the Tokyo Night colours. A font or colour file you
already have in `~/.termux` is left alone. Open a new session, then run `core-doctor` to check
it. It is safe to run again. `--dry-run` shows everything it would do and changes nothing;
`--links-only` skips the packages.

Plan for about SIZE_HERE of storage. The languages are most of it: delete the ones you do not
want from `install/packages.txt` first.

## Updating

`up` updates every package. It always does all of them, because Termux keeps one version of each
library and a half-updated system can stop working.

`maint-run` does the daily maintenance when you ask for it. There is no nightly job: Android
stops programs that run in the background.

## What is different on Android

- Languages (Node, Python, Go, Ruby, Rust, Lua) come from `pkg`, not `mise`, and Neovim uses the
  language servers from `pkg`. Programs built for ordinary Linux do not run here.
- `btop`, `jc`, `jnv`, `ast-grep`, `sesh` and the 1Password command have no Termux package, so
  they are left out.
- Copying works as it is. Pasting with `pbpaste` needs the separate
  [Termux:API](https://f-droid.org/packages/com.termux.api/) app; otherwise long-press and paste.
- Every session opens in the same tmux, so open more shells inside it (`Ctrl-a c`) rather than
  from the app's side menu.
- Android 12 and newer can stop programs when many run at once. Termux says
  `[Process completed (signal 9)]` when that happens.

## What is in this layer

- `bootstrap.sh`: installs the packages and links everything
- `install/packages.txt`: the package list
- `os/termux.zsh`: paths, `pkg` shortcuts, tmux on login ([the list](aliases.md))
- `os/termux.capabilities`: how Core's `up` and `core-doctor` work here
- `test/`: `make test` runs anywhere; `test/full-install.sh` runs in Termux's image
- `core/`: the shared layer, vendored from
  [dotfiles-core](https://github.com/dotgibson/dotfiles-core). Never edit it here; it arrives
  as a pull request with each Core release

`make help` lists the local checks.

## License

MIT. See [`LICENSE`](LICENSE).

<!-- Markdown Links & Images -->
[dotgibson-shield]: https://img.shields.io/github/v/release/dotgibson/dotfiles-core?style=plastic&label=dotgibson&labelColor=181717&logo=data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAIAAAD8GO2jAAAF1klEQVR4nLSWbUxT7RnHr9PT09MXSltaoC9QXkqR16Iwhb0Iw8VYYE7jPri5aBaZzpmFZbpolpn4QeMyM%2BM%2B7MVt0Q9LNJIlxCzqxGWS6aKAig51vBQKIi3QltpCS0%2Fbc879pD1N3%2Bnz4fG5Pl2977v%2F331d131f5%2BZrddWQZAgAgy9uCRlefICzT6GeIsP%2FXF15kahmu9JglGmLRQoRQdIQWgu77BuWGe%2Fo%2BOqym8odApaWomTT1%2Bl2HqirahaTuJ9kQMggkgYhDRGfRiQDZBi9fuf52%2BD7l1b3ZhRcmq%2FMnBHmibuO7fvWoTalVoDjQRwL8RGgEOtzB0MbtBDnkRjGR0AgTK%2BQfNukr1LKXlhXKZpJSxTKGoFSq9vf16tQ8%2FiEh094Vu0L449mLGMup20DRWuFYVCiFm%2BvU36nTbOlMB%2BnCDxIOBzhvv6nFpc3TS0dUKDRHzh1Jk9O8wlPYN326Oa%2FJobnN8shAOxqKjrdXa8WSnGKWPewR%2FuHLG5P8oKUFJHi%2FH19F6UKEQ%2BnbJap27%2B%2BtWR15VAHgLkV%2F%2F0xW6OuQCfNE4PgmyX6f0xZKYbJDuj43lmtoYqHU%2FaZdwNXr4eoUG51zqgw%2B%2FCtrbm0UCeRynBhqVj2YC4RNC%2FuqStbKkydAODzeO7%2B6QYTpnOIYgB729R729RY9DAGafb0wDOHLwAA5vKK1mJNFoCpsxeLLn%2Fy91uU359719%2FfVXL%2BSM35IzU9rcXciCcQujz0imOfbGhOB0jkGo2hFQBW7Quzr0Zzq6vyBT%2FuKY%2BHErfBmQWLK1Lhr6l1OkleCqC0poPb%2FuTwv3OrA8DPDhgkokgLmLX77o86kqcGJmaj5xjr1JWlAAr1Js75MDEGAAI%2B1mvWX%2F1JY29XmYDPS5ZoNsrM24si1xSh3%2FRbGBYlz%2F73g41ztqliqYv1onyVHgDocMjjXASAKycavlqnZBHa2ajcasjv%2B8MbAPhRV9nI5MezB41crIPPHWOW9Gtl9XhDDCMCokIqSwGQ4shvyucFhEQCnqlSdm9k%2BdKt6XM%2FqO7aof7t8YbIIW5SHdpVIhUTAOAP0L8bmM3MHgJwByidQCgnhSmAqOEYnQ8AgRBr%2FuUzKsgggIs3pyVCfkeTCgAmFtaNOgm39C%2F3511r2W8JYvIAJbIaAwQ3vKAEoVgRaTQIBYKxqxgMs6euvdUXiQDgeHd5rV7K1fb2kC2rOgaYghQBMJ5grI3HUGuuhQiNIOWq8sy%2FLTgCKplgT0ZtCyprWw7%2FvKCyNr6yQqYg8cim59a9KQDnwv84R1%2F99UwAzsMya4vxeOYLN7YePGG%2BcAPjxXS%2BoavknFfOlRTAh8nHKNqLa1v2ZwK6dxQZtHk5ahu3%2FcYmLsoh%2B%2FsUgN%2BztDQzEvkYFBurGnan%2FS1%2B1P98L1FbxLIPzh193X%2FtwbmjiGUBYHd5nVFRCABPlxdtfh%2B3LHGKxof%2Bqo90C6yj58yi9Tm1kWjr94ZXsGhTuDuynAx2z0245yY4X06Kf9HWFd0N%2BuPbsUR64%2B3a57Erig2qIoOIlJSUNE69GWTZRFufXvRNL%2Fo2ywyJE1fMP6xWqHBEP5yfvP7%2FbAAAsFufG01mkVCqkGvLyrbNTD2mw9kfDckmE0oudx9rUZfhiF5Zd%2F%2F00QDF0NkBTJhanB3e0riHJIRKhXarqWfdu%2Bx0WnOot1ftuNR90lhQzEO0L7B2YvCm3b%2BWNI%2ByffSLq757%2BPcquYaIvBtgdcXycuzO9MzTFdccd9IwDNMVlDaXbzPXtxsVhQRDEQzl8i6d%2Buf12Y%2BONDVMo6vOfHWJxHLz3l811u8WAEZABCNAAHSI8n8k2HABKRJjLJ8JECxFMAE%2BHXhiGb7yn35vcCNDKVsEcSuv%2BEpn%2B7Etla0CwAQIOBLBhrkt85kAnwm8mX95e%2FTOa9vUZiIxQI43r0Kura9uN5SYNMoyuVDGZ2nK73C65iy28Rezo44152bSKYAvz3ifVA1lDn0WAAD%2F%2F%2FWvXexgMwqgAAAAAElFTkSuQmCC
[dotgibson-url]: https://github.com/dotgibson/dotfiles-core/releases/latest
[ci-shield]: https://img.shields.io/github/check-runs/dotgibson/dotfiles-Termux/main?style=plastic&logo=githubactions&logoColor=white&label=CI
[ci-url]: https://github.com/dotgibson/dotfiles-Termux/actions?query=branch%3Amain
[lastcommit-shield]: https://img.shields.io/github/last-commit/dotgibson/dotfiles-Termux?branch=main&style=plastic&logo=git&logoColor=white
[contributors-shield]: https://img.shields.io/github/contributors/dotgibson/dotfiles-Termux.svg?style=plastic&logo=github
[contributors-url]: https://github.com/dotgibson/dotfiles-Termux/graphs/contributors
[forks-shield]: https://img.shields.io/github/forks/dotgibson/dotfiles-Termux.svg?style=plastic&logo=github
[forks-url]: https://github.com/dotgibson/dotfiles-Termux/network/members
[stars-shield]: https://img.shields.io/github/stars/dotgibson/dotfiles-Termux.svg?style=plastic&logo=github
[stars-url]: https://github.com/dotgibson/dotfiles-Termux/stargazers
[issues-shield]: https://img.shields.io/github/issues/dotgibson/dotfiles-Termux?style=plastic&logo=github
[issues-url]: https://github.com/dotgibson/dotfiles-Termux/issues
[license-shield]: https://img.shields.io/github/license/dotgibson/dotfiles-Termux.svg?style=plastic
[license-url]: https://github.com/dotgibson/dotfiles-Termux/blob/main/LICENSE
