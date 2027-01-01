#!/usr/bin/env bash
# test/full-install.sh — install everything in a throwaway Termux and check it.
# Run by .github/workflows/termux.yml inside Termux's own image, through Termux's `login`, which
# sets up what the app sets up. It refuses unless CI says the machine is a throwaway.
set -uo pipefail
[[ "$(uname -o)" == Android ]] || { echo "Termux only" >&2; exit 1; }
[[ "${CI:-}" == true ]] || { echo "throwaway machines only (CI is not set)" >&2; exit 1; }

rc=0
ok() { printf '  ok   %s\n' "$*"; }
bad() {
  printf '  FAIL %s\n' "$*" >&2
  rc=1
}
check() { # check <what> <command...>
  local what="$1" out
  shift
  if out="$("$@" 2>&1)"; then ok "$what"; else bad "$what: $(tail -n 15 <<<"$out")"; fi
}
section() { printf '\n== %s\n' "$*"; }
export DOTFILES_NO_AUTOTMUX=1 TERM=xterm-256color

section "what README.md says to do first"
apt_quiet=(-y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)
pkg upgrade "${apt_quiet[@]}" || bad "pkg upgrade"
pkg install "${apt_quiet[@]}" git || bad "pkg install git"

# A copy this user owns, as a clone would be.
cp -R "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)" "$HOME/dotfiles-Termux"
cd "$HOME/dotfiles-Termux" || exit 1
git config --global --add safe.directory "$HOME/dotfiles-Termux"

section "package names"
test/check-packages.sh || bad "check-packages"

section "bootstrap"
./bootstrap.sh || bad "bootstrap exited $?"
section "bootstrap again changes nothing"
if ./bootstrap.sh >"$TMPDIR/second.log" 2>&1; then ok "second run"; else bad "second run: $(tail -n 30 "$TMPDIR/second.log")"; fi
if grep -E 'Nerd Font|colours →|default shell' "$TMPDIR/second.log"; then bad "the second run did these again"; fi
export PATH="$HOME/.local/bin:$PATH"

section "every tool is on PATH and starts"
for t in zsh tmux eza bat fd rg zoxide fzf delta tldr dust procs sd duf gron glow gum xh \
  doggo yq jj difft ouch lnav gping hyperfine viddy watchexec carapace git-absorb shellcheck \
  shfmt starship atuin yazi lazygit gh uv nvim tree-sitter cc clangd make node npm python3 pip go \
  ruby gem cargo lua5.4 luarocks lua-language-server stylua gopls golangci-lint rust-analyzer taplo \
  marksman buf ruff ty curl wget jq w3m direnv gawk unzip tput ifconfig ssh; do
  command -v "$t" >/dev/null || {
    bad "missing: $t"
    continue
  }
  # 126/127 and a signal mean the program could not run at all; anything else is its own answer.
  case "$t" in
  tmux | ssh | ifconfig | go | lua5.4 | tput) continue ;;
  esac
  timeout 30 "$t" --version </dev/null >"$TMPDIR/v" 2>&1
  code=$?
  if ((code >= 124)); then bad "$t does not start (exit $code): $(head -n 3 "$TMPDIR/v")"; fi
done

section "how the app looks"
if [[ "$(head -c 4 "$HOME/.termux/font.ttf" | od -An -tx1 | tr -d ' \n')" == 00010000 ]]; then ok "font"; else bad "~/.termux/font.ttf is not a font"; fi
if [[ "$(grep -cE '^(color[0-9]+|background|foreground|cursor)=#[0-9a-f]{6}$' "$HOME/.termux/colors.properties")" == 19 ]]; then
  ok "colours"
else
  bad "colours: $(cat "$HOME/.termux/colors.properties")"
fi
echo 'color0=#000000' >"$HOME/.termux/colors.properties"
./bootstrap.sh --links-only >/dev/null 2>&1
if [[ "$(cat "$HOME/.termux/colors.properties")" == 'color0=#000000' ]]; then ok "your own colours are left alone"; else bad "bootstrap replaced the user's colours"; fi
rm "$HOME/.termux/colors.properties"
./bootstrap.sh --links-only >/dev/null 2>&1

section "the login shell"
# login starts the shell a new session in the app would get.
# shellcheck disable=SC2016  # the new shell expands it, not this one
if [[ "$("$PREFIX/bin/login" -c 'echo "zsh=$ZSH_VERSION"' 2>/dev/null | tail -n 1)" == zsh=5* ]]; then ok "zsh"; else bad "a new session is not zsh: $(ls -l "$HOME/.termux")"; fi

section "the shell"
zsh -lic 'core-doctor' </dev/null 2>&1 | tail -n 70
complaint="$(zsh -lic true </dev/null 2>&1 >/dev/null)"
if [[ -z "$complaint" ]]; then ok "zsh starts without a complaint"; else bad "zsh says: $complaint"; fi
addresses="$(zsh -ic localip </dev/null 2>/dev/null)"
if [[ "$addresses" == *.*.* ]]; then ok "localip: $addresses"; else bad "localip printed: $addresses"; fi

section "up"
for mode in -n -y; do
  if out="$(zsh -ic "up $mode" </dev/null 2>&1)"; then
    ok "up $mode: $(tail -n 3 <<<"$out")"
  else
    bad "up $mode: $(tail -n 30 <<<"$out")"
  fi
done

section "tmux"
check "tmux starts" tmux new-session -d -s t
# Set by the last line of Core's tmux.conf, so it proves the whole file was read.
check "tmux read the configuration" tmux show-environment -g TMUX_PLUGIN_MANAGER_PATH
tmux show-messages | tail -n 5
check "a key binding's shell runs" tmux run-shell 'true'
check "status bar script" bash core/tmux/scripts/tmux-netinfo.sh
bash core/tmux/scripts/tmux-netinfo.sh
echo
tmux kill-server

section "Neovim"
timeout 900 nvim --headless '+Lazy! restore' +qa >"$TMPDIR/nvim.log" 2>&1 || bad "plugin install: $(tail -n 20 "$TMPDIR/nvim.log")"
timeout 120 nvim --headless README.md +qa 2>&1 | tee "$TMPDIR/nvim2.log"
code=$?
if ((code)) || grep -qE 'E[0-9]+:|Error' "$TMPDIR/nvim2.log"; then bad "Neovim starts with errors (exit $code)"; else ok "Neovim starts"; fi
nvim --headless --clean "+lua io.write(vim.inspect(vim.uv.os_uname()), ' android=', vim.fn.has('android'), ' termux=', vim.fn.has('termux'), ' linux=', vim.fn.has('linux'), '\n')" +qa 2>&1

section "the maintenance job, by hand"
# Through zsh, as `maint-run` is: its zshenv says where the job's lock goes.
timeout --foreground 1800 zsh -c 'bash core/maint/dotfiles-maint.sh' >"$TMPDIR/maint.log" 2>&1 || bad "maint exited $?"
tail -n 80 "$TMPDIR/maint.log"
if grep '✗' "$TMPDIR/maint.log"; then
  bad "the maintenance job reported a failure"
elif grep -q 'dotfiles-maint done' "$TMPDIR/maint.log"; then
  ok "maintenance job"
else
  bad "the maintenance job did nothing"
fi
ls "$HOME/.local/share/nvim/mason/bin" 2>/dev/null

section "size"
du -sh "$PREFIX" "$HOME"

exit "$rc"
