#!/bin/bash
# Generated for Bash 3.2 or newer. Run from a terminal to keep prompts interactive.
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }
product='BHCC Code'
command_name='bhcc-code'
case "$(uname -s)" in
  Darwin) platform=macOS; file='BHCC-Code-macOS.tar.gz'; url='https://raw.githubusercontent.com/profpradeep/BHCCCode/main/BHCC-Code-macOS.tar.gz'; expected='d55571976d9f3f4a534939d875abef33b2b291fdf325805f33e1f77a967c7552' ;;
  Linux) platform=Linux; file='BHCC-Code-Linux.tar.gz'; url='https://raw.githubusercontent.com/profpradeep/BHCCCode/main/BHCC-Code-Linux.tar.gz'; expected='035e24962d6f5edc82d89bf65111f231627d516a0304add2db2d526c1fbdae37' ;;
  *) fail 'This installer requires macOS or Linux.' ;;
esac
case "$platform:$(uname -m)" in
  macOS:x86_64|macOS:arm64|Linux:x86_64|Linux:aarch64|Linux:arm64) ;;
  *) fail "Unsupported architecture for $platform: $(uname -m)" ;;
esac
verify=false
case "$#:${1:-}" in
  0:) ;;
  1:--verify-only) verify=true ;;
  *) fail 'Usage: bash install.sh [--verify-only]' ;;
esac
root=${HATCH_HOME:-"$HOME/.hatch"}
[[ "$root" == /* ]] || fail 'HATCH_HOME must be an absolute path.'
command -v tar >/dev/null || fail 'Install tar with gzip support and try again.'
if command -v sha256sum >/dev/null; then
  digest=(sha256sum)
elif command -v shasum >/dev/null; then
  digest=(shasum -a 256)
else
  fail 'Install sha256sum or shasum and try again.'
fi

if ! "$verify"; then
  printf 'Install or update %s for %s in %s.\n' "$product" "$platform" "$root"
  printf '%s\n' 'Setup may install Git, VS Code, Node.js, Homebrew and extensions, update PATH and create a desktop shortcut.'
  printf 'Continue? [Y/n] '
  IFS= read -r answer || fail 'Run the installer from an interactive terminal.'
  case "$answer" in ''|y|Y|yes|Yes|YES) ;; *) echo 'Cancelled.'; exit 0 ;; esac
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/hatch-install.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP
archive="$work/package.tar.gz"
if [[ -n "$url" ]]; then
  command -v curl >/dev/null || fail 'Install curl and try again.'
  printf 'Downloading %s...\n' "$file"
  curl -q -fsSL --proto '=https' --proto-redir '=https' --output "$archive" "$url" ||
    fail "Could not download $file. Check your connection and retry."
else
  [[ -f "$0" ]] || fail 'Run the local installer beside its archives or rebuild with --download-base-url.'
  cp "$(dirname -- "$0")/$file" "$archive"
fi
actual=$("${digest[@]}" < "$archive")
[[ "${actual%% *}" == "$expected" ]] || fail "SHA-256 verification failed for $file. Setup was not started."
mkdir "$work/package"
tar -xzf "$archive" -C "$work/package"
payload="$work/package"
[[ -f "$payload/scripts/bootstrap.sh" && -f "$payload/cli/branding.json" &&
   -f "$payload/cli/bin/$command_name.js" && -f "$payload/vscode-profile/settings.json" ]] ||
  fail 'The verified package is incomplete.'
if "$verify"; then
  printf 'Verified %s for %s. No installation performed.\n' "$product" "$platform"
  exit 0
fi
/bin/bash "$payload/scripts/bootstrap.sh"
printf 'Open a new terminal and run %s doctor.\n' "$command_name"
