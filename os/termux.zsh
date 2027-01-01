# os/termux.zsh — the Termux interactive layer, linked to $ZDOTDIR/80-os.zsh and loaded after
# Core. Termux-only bits: PATH, clipboard names, pkg aliases, Android helpers.
[[ $- == *i* ]] || return 0

# ── PATH: user-local bins first (Core's `clip` scripts and cargo tools land here) ─
[[ -d "$HOME/.local/bin" && ":$PATH:" != *":$HOME/.local/bin:"* ]] && export PATH="$HOME/.local/bin${PATH:+:$PATH}"
[[ -d "$HOME/.cargo/bin" && ":$PATH:" != *":$HOME/.cargo/bin:"* ]] && export PATH="$HOME/.cargo/bin${PATH:+:$PATH}"

# ── clipboard: the muscle-memory names, over Core's cross-OS scripts ──────────
# `clip` hands the text to the Termux app itself, so copying needs nothing else. Reading the
# clipboard needs the separate Termux:API app.
command -v clip >/dev/null && alias pbcopy='clip'
command -v termux-clipboard-get >/dev/null && alias pbpaste='termux-clipboard-get'

# ── conveniences ──────────────────────────────────────────────────────────────
# This checkout, wherever it was cloned: the layer is sourced through a symlink into it.
_termux_repo="${${(%):-%N}:A:h:h}"
if [[ -d "$_termux_repo/os" && -f "$_termux_repo/bootstrap.sh" ]]; then
  alias dotsync="cd ${(q)_termux_repo}"
else
  alias dotsync='cd "$HOME/dotfiles-Termux"'   # the documented clone path
fi
unset _termux_repo

# Opens a file or a link with an Android app.
command -v termux-open >/dev/null && alias open='termux-open'

# localip — interface + IPv4 for everything but loopback. ifconfig complains about each
# interface Android will not describe, and still prints the rest.
localip() {
  ifconfig 2>/dev/null | awk '/^[a-z]/ { sub(":", "", $1); i = $1 } $1 == "inet" && i !~ /^lo/ { print i, $2 }'
}

# ── pkg ───────────────────────────────────────────────────────────────────────
alias pkgu='pkg upgrade'
alias pkgi='pkg install'
alias pkgs='pkg search'
alias pkgqs='pkg list-installed'
alias pkgr='pkg uninstall'
alias pkgwhat='dpkg -S'                # which package owns a file
alias pkgfiles='pkg files'             # what a package installed
alias pkginfo='pkg show'
alias pkgorphans='apt-get autoremove'  # shows the list and asks
alias pkgclean='pkg clean'

# ── auto-start/attach tmux for interactive terminals ──────────────────────────
# Skipped inside tmux, without a TTY, and under the fleet's one opt-out, DOTFILES_NO_AUTOTMUX.
if command -v tmux >/dev/null 2>&1 \
   && [[ -z "$TMUX" && -z "${DOTFILES_NO_AUTOTMUX:-}" && -t 1 ]]; then
  # Core sets detach-on-destroy off globally; back on for this session, or closing it drops
  # you into another one instead of ending the login.
  _termux_tmux_s="${DOTFILES_TMUX_SESSION:-main}"
  tmux attach -t "$_termux_tmux_s" \; set-option -t "$_termux_tmux_s" detach-on-destroy on 2>/dev/null \
    || tmux new-session -s "$_termux_tmux_s" \; set-option -t "$_termux_tmux_s" detach-on-destroy on
  unset _termux_tmux_s
fi
