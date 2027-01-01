#!/usr/bin/env bash
# dotfiles-Termux/bootstrap.sh
# ──────────────────────────────────────────────────────────────────────────────
# Set up Termux, the terminal app for Android, and wire up the dotfiles. Idempotent, safe to
# re-run. This is the OS-NATIVE layer; Core (zsh/tmux/nvim/git) is vendored under core/.
#
# SHAPE: this file DECLARES what it is and DEFINES the hooks that are Termux's, then hands
# over to Core's bootstrap driver, blib_main (core/lib/bootstrap-lib.sh): the flag loop, the
# Core symlinks, the os/ overlays, the ~/.zshrc loader and the closing report all run from
# that one definition.
#
# NO ROOT, ANYWHERE. Everything Termux installs belongs to the app's own user, and apt there
# refuses to run as root.
# ──────────────────────────────────────────────────────────────────────────────
# `-E` so the ERR trap below fires inside functions too.
set -eEuo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
# zsh/zshenv.zsh points every new shell here, so .zshrc has to land here too, whatever the
# shell running this exports.
export ZDOTDIR="$CONFIG/zsh"

# ── what this bootstrap IS (read by blib_main) ────────────────────────────────
# shellcheck disable=SC2034  # read by the vendored driver, which shellcheck cannot see
BOOTSTRAP_NAME="Termux"
# shellcheck disable=SC2034
BOOTSTRAP_OS=termux
# A package that did not install is exit 1: a skipped name is a rename or a drop.
# shellcheck disable=SC2034
BOOTSTRAP_STRICT_DEFAULT=1
# shellcheck disable=SC2034
BLIB_STRICT_WHY="a package that did not install is exit 1 here, always"
# No sudo to look for, and no keepalive to start.
# shellcheck disable=SC2034
BOOTSTRAP_SU=lazy
# Termux keeps the login shell in ~/.termux, not /etc/passwd, so Core's step cannot set it;
# _termux_login_shell does.
# shellcheck disable=SC2034
BOOTSTRAP_LOGIN_SHELL=0

# shellcheck disable=SC2329  # the hooks below are called by the vendored driver
bootstrap_usage() {
  cat <<'USAGE'
bootstrap.sh — set up Termux on Android and wire up dotfiles.

  ./bootstrap.sh                 full: packages + symlinks + font and colours + zsh
  ./bootstrap.sh --links-only    just (re)create symlinks (no packages, no download)
  ./bootstrap.sh --dry-run       preview EVERYTHING, change nothing

Needs git first: pkg upgrade && pkg install git

Exit codes: 0 wired and every install completed · 1 wired, but something did not
  install (listed above the exit line) · 2 usage.
USAGE
}

# ── vendored core/ present? (inline: can't source a lib out of core/ before this) ─
for _req in core/zsh/loader.zsh core/lib/ux.sh core/lib/bootstrap-lib.sh core/lib/desktop-lib.sh; do
  [[ -e "$DOTFILES/$_req" ]] || {
    echo "vendored core/ missing or incomplete (need $_req) — run make sync in dotfiles-core" >&2
    exit 1
  }
done
unset _req
# shellcheck source=core/lib/ux.sh
source "$DOTFILES/core/lib/ux.sh"
# shellcheck source=core/lib/bootstrap-lib.sh
source "$DOTFILES/core/lib/bootstrap-lib.sh"
# For its pinned Nerd Font version and checksum only; there is no desktop here.
# shellcheck source=core/lib/desktop-lib.sh
source "$DOTFILES/core/lib/desktop-lib.sh"

# Fail loud and located. The BASH_SUBSHELL guard matters: `-E` carries the trap into
# substitutions, where a `read` returning 1 at EOF is normal. A `return N` is the driver
# handing its verdict up, and it has already said why.
_bootstrap_err() {
  local rc="$1" line="$2" cmd="$3"
  ((BASH_SUBSHELL > 0)) && return 0
  [[ "$cmd" == return* ]] && return 0
  blib_warn "bootstrap FAILED (exit $rc) at ${BASH_SOURCE[0]}:${line}: ${cmd}"
  exit "$rc"
}
trap '_bootstrap_err "$?" "$LINENO" "$BASH_COMMAND"' ERR

# ── guard ─────────────────────────────────────────────────────────────────────
_on_termux() { [[ "$(uname -o 2>/dev/null)" == Android && -n "${PREFIX:-}" && -x "$PREFIX/bin/pkg" ]]; }

# Only a run that would INSTALL needs Termux. Links and previews are allowed anywhere, so
# `make test` proves the wiring on the Linux runner too.
# shellcheck disable=SC2329
bootstrap_guard() {
  # Core's home-folder mode downloads programs built for ordinary Linux. Android cannot run
  # them, and a normal install here is already inside the app's own folder.
  if [[ "${BLIB_HOME_ONLY:-0}" == 1 ]]; then
    echo "--home-only is not for Termux: a normal install here never needs admin rights." >&2
    exit 2
  fi
  _on_termux && return 0
  if ((BLIB_LINKS_ONLY)) || _blib_dry; then
    blib_warn "this is not Termux — going on, because this run installs nothing"
    return 0
  fi
  echo "This bootstrap targets Termux on Android; uname says $(uname -o 2>/dev/null || uname -s)." >&2
  exit 1
}

# ── the package list ──────────────────────────────────────────────────────────
# blib_read_pkgs_into, not mapfile over a process substitution: that would lose the read's
# exit status and turn a missing list into an empty one.
PKGS=()
_termux_packages() {
  blib_read_pkgs_into PKGS "$DOTFILES/install/packages.txt" || exit 1
  ((${#PKGS[@]})) || {
    blib_warn "no packages parsed from $DOTFILES/install/packages.txt — refusing to continue"
    exit 1
  }
}

# shellcheck disable=SC2329
bootstrap_check() {
  _blib_dry || return 0
  _termux_packages
  blib_say "would run: pkg upgrade, then install ${#PKGS[@]} packages from install/packages.txt"
  blib_say "would install: ${PKGS[*]}"
  blib_say "would put JetBrainsMono Nerd Font and the Tokyo Night colours in ~/.termux, unless you have your own"
}

# Keep an edited configuration file when a package brings a new one, and never stop to ask.
_TERMUX_APT=(-y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)

# shellcheck disable=SC2329
bootstrap_provision() {
  _termux_packages
  # The whole system first. Termux is rolling and keeps one version of each library, so a new
  # package beside old ones can fail to start.
  blib_say "pkg upgrade"
  pkg upgrade "${_TERMUX_APT[@]}"

  blib_say "packages (${#PKGS[@]} from install/packages.txt)"
  if pkg install "${_TERMUX_APT[@]}" "${PKGS[@]}"; then
    blib_ok "packages installed (${#PKGS[@]} requested)"
  else
    # apt drops the whole request over one unknown name.
    blib_say "bulk install hit a snag — retrying package by package"
    local p
    for p in "${PKGS[@]}"; do
      pkg install "${_TERMUX_APT[@]}" "$p" ||
        blib_note_fail "package '$p' — did not install; it may be renamed or dropped: pkg search $p"
    done
  fi

  _termux_font
}

# ── how the app looks ─────────────────────────────────────────────────────────
# Termux reads one font and one colour file from ~/.termux. A file this script did not write
# is yours and is left alone.

# The icons in the prompt, the bar and eza need a Nerd Font. The `Mono` cut, because Termux
# squeezes any glyph that is wider than one cell.
# shellcheck disable=SC2329
_termux_font() {
  local dest="$HOME/.termux/font.ttf" name=JetBrainsMonoNerdFontMono-Regular.ttf tmp got
  local url="https://github.com/ryanoasis/nerd-fonts/releases/download/v${_BLIB_NERDFONT_VERSION}/JetBrainsMono.tar.xz"
  [[ -e "$dest" ]] && return 0
  tmp="$(mktemp -d)"
  blib_say "JetBrainsMono Nerd Font $_BLIB_NERDFONT_VERSION (pinned download, sha256-checked)"
  if ! curl -fsSL --retry 3 --retry-delay 2 -o "$tmp/font.tar.xz" "$url"; then
    blib_note_fail "nerd font: download failed — icons will be boxes; re-run to try again"
  elif got="$(sha256sum "$tmp/font.tar.xz" | cut -d' ' -f1)" && [[ "$got" != "$_BLIB_NERDFONT_MONO_SHA256" ]]; then
    blib_note_fail "nerd font: SHA-256 mismatch (expected $_BLIB_NERDFONT_MONO_SHA256, got $got) — refused to install"
  elif ! { tar -xf "$tmp/font.tar.xz" -C "$tmp" "$name" && mkdir -p "$HOME/.termux" && cp "$tmp/$name" "$dest"; }; then
    blib_note_fail "nerd font: could not unpack $name — icons will be boxes"
  else
    blib_ok "JetBrainsMono Nerd Font → ~/.termux/font.ttf"
  fi
  rm -rf "$tmp"
}

# The fleet's palette, read from the block Core generates for its Linux desktop's terminal, so
# no colour is typed here.
_TERMUX_COLORS_MARK="# written by dotfiles-Termux; delete this line to keep your own colours"
# shellcheck disable=SC2329
_termux_colors() {
  local src="$DOTFILES/core/linux-desktop/alacritty/alacritty.toml" dest="$HOME/.termux/colors.properties" new
  [[ -e "$dest" ]] && ! grep -qxF "$_TERMUX_COLORS_MARK" "$dest" && return 0
  new="$(awk -v mark="$_TERMUX_COLORS_MARK" '
    BEGIN {
      print mark
      n = split("black red green yellow blue magenta cyan white", names, " ")
      for (i = 1; i <= n; i++) slot[names[i]] = i - 1
    }
    /^\[/ { table = $0; next }
    $2 != "=" { next }
    # \042 is a double quote. A bare one hides the rest of this file from the checks in Core.
    { gsub(/\042/, "", $3) }
    table == "[colors.primary]" && $1 == "background" { print "background=" $3; count++ }
    table == "[colors.primary]" && $1 == "foreground" { print "foreground=" $3; print "cursor=" $3; count++ }
    table == "[colors.normal]" && $1 in slot { print "color" slot[$1] "=" $3; count++ }
    table == "[colors.bright]" && $1 in slot { print "color" slot[$1] + 8 "=" $3; count++ }
    END { exit count != 18 }
  ' "$src")" || {
    blib_note_fail "colours: core's Alacritty palette is not in the form this script reads"
    return 0
  }
  [[ -e "$dest" && "$(cat "$dest")" == "$new" ]] && return 0
  if _blib_dry; then
    blib_say "would write $dest"
    return 0
  fi
  mkdir -p "$HOME/.termux"
  printf '%s\n' "$new" >"$dest"
  blib_ok "Tokyo Night colours → ~/.termux/colors.properties"
}

# ── the login shell ───────────────────────────────────────────────────────────
# Termux's own chsh writes the link ~/.termux/shell.
# shellcheck disable=SC2329
_termux_login_shell() {
  blib_want zsh || return 0
  [[ -x "$PREFIX/bin/zsh" ]] || return 0
  [[ "$(readlink "$HOME/.termux/shell" 2>/dev/null)" == "$PREFIX/bin/zsh" ]] && return 0
  if _blib_dry; then
    blib_say "would set the login shell to zsh"
  elif chsh -s zsh; then
    blib_ok "default shell -> zsh (applies to NEW sessions)"
  else
    blib_note_fail "login shell: chsh failed — set it by hand: chsh -s zsh"
  fi
}

# ── this repo's own links ─────────────────────────────────────────────────────
# shellcheck disable=SC2329
bootstrap_wire_post_loader() {
  if blib_want zsh; then
    blib_link "$DOTFILES/zsh/zshenv.zsh" "$HOME/.zshenv"
    blib_link "$DOTFILES/zsh/zprofile.zsh" "$CONFIG/zsh/.zprofile"
  fi
  _on_termux || return 0
  _termux_colors
  _termux_login_shell
  # Shows a new font or new colours at once. It talks to the app, so a failure means nothing.
  _blib_dry || termux-reload-settings >/dev/null 2>&1 || true
}

# shellcheck disable=SC2329
bootstrap_closing() { # <degraded 0|1>
  # shellcheck disable=SC2034  # read by the driver's closing line
  BLIB_NEXT_HINT="open a new session or: exec zsh — then verify with:  core-doctor"
  return 0
}

blib_main "$@"
