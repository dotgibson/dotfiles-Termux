#!/usr/bin/env bash
# test/check-packages.sh — is install/packages.txt well-formed, and does every name in it
# still exist in Termux's repository? Installs nothing.
#
# The duplicate check runs anywhere. Resolution needs Termux's own catalogue, so it runs there
# only: the termux workflow runs it in Termux's image.
#
# Exit codes: 0 fine (or not Termux) · 1 could not check · 2 a name failed.
set -uo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." || exit 1
# shellcheck source=core/lib/ux.sh
source core/lib/ux.sh || exit 1
# shellcheck source=core/lib/bootstrap-lib.sh
source core/lib/bootstrap-lib.sh || exit 1

manifest="${1:-install/packages.txt}"
# The same parser bootstrap.sh uses, so this checks the names that would be installed.
pkgs=()
blib_read_pkgs_into pkgs "$manifest" || exit 1
((${#pkgs[@]})) || {
  echo "$manifest parsed to zero package names" >&2
  exit 1
}
echo "$manifest: ${#pkgs[@]} names"

rc=0
dupes="$(printf '%s\n' "${pkgs[@]}" | sort | uniq -d)"
if [[ -n "$dupes" ]]; then
  printf 'listed twice:\n%s\n' "$dupes" >&2
  rc=2
fi

# Ask the OS, not `command -v apt-get`: Debian's catalogue would answer a different question.
if [[ "$(uname -o 2>/dev/null)" != Android ]]; then
  echo "not Termux: names not looked up (the termux workflow does that)"
  exit "$rc"
fi

# An empty catalogue would call every name missing. That is not an answer.
if ! apt-cache show termux-tools >/dev/null 2>&1; then
  echo "apt has no catalogue yet: run 'pkg update' first" >&2
  exit 1
fi
missing=()
for p in "${pkgs[@]}"; do
  apt-cache show "$p" >/dev/null 2>&1 || missing+=("$p")
done
if ((${#missing[@]})); then
  printf 'not in the package repository (renamed or dropped):\n' >&2
  printf '    %s\n' "${missing[@]}" >&2
  echo "Look for a new name with 'pkg search'" >&2
  exit 2
fi
echo "all names resolve"
exit "$rc"
