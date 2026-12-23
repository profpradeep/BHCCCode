#!/bin/bash
# Generated for Bash 3.2 or newer. Run from a terminal to keep prompts interactive.
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }
product='BHCC Code'
command_name='bhcc-code'
# Sourced by the extracted installer and embedded in the download installer.
start_install_log() {
  local desktop="$HOME/Desktop" dir file
  if command -v xdg-user-dir >/dev/null; then
    desktop="$(xdg-user-dir DESKTOP 2>/dev/null || printf '%s' "$desktop")"
  fi
  if ! command -v tee >/dev/null; then
    echo 'Cannot save the installation log. Please save any terminal errors.' >&2
    return
  fi
  for dir in "$desktop" "$HOME"; do
    [[ -d "$dir" ]] || continue
    file="$dir/$1-Install-$(date +%Y%m%d-%H%M%S)-$$.log"
    if (umask 077; set -C; : > "$file") 2>/dev/null; then
      [[ -t 1 ]] && export HATCH_INSTALL_TERMINAL=1
      install_log_file="$file"
      exec > >(tee -a "$file") 2> >(tee -a "$file" >&2)
      trap 'finish_install_log "$?"' EXIT
      return
    fi
  done
  echo 'Cannot save the installation log. Please save any terminal errors.' >&2
}

finish_install_log() {
  if [[ ( "$1" == 0 || "$1" == 130 ) && "${install_issues:-0}" == 0 ]]; then
    rm -f -- "$install_log_file" || echo "Could not remove temporary installation log: $install_log_file" >&2
    return
  fi
  if [[ "$1" != 0 ]]; then echo "Installer exit code: $1"; fi
  echo "Please email the installation log to your instructor."
  echo "Review the log for private information before attaching it."
  echo "$install_log_file"
}

install_log_file=''
install_issues=0
if [[ $# == 0 ]]; then start_install_log 'BHCC-Code'; fi
case "$(uname -s)" in
  Darwin) platform=macOS; file='BHCC-Code-macOS.tar.gz'; url='https://raw.githubusercontent.com/profpradeep/BHCCCode/main/BHCC-Code-macOS.tar.gz'; expected='0540871c7d86a7109fe6343634c1fb0b0f765b33c3da99fd2da8e9f451df2cf4' ;;
  Linux) platform=Linux; file='BHCC-Code-Linux.tar.gz'; url='https://raw.githubusercontent.com/profpradeep/BHCCCode/main/BHCC-Code-Linux.tar.gz'; expected='66615fcfd08c31e4a4e5f90a22f15892b900018f075652e6159ea248000606a1' ;;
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
cleanup() {
  local status=$?
  if [[ -s "$work/issues" ]]; then install_issues=1; fi
  rm -rf -- "$work"
  if [[ -n "$install_log_file" ]]; then finish_install_log "$status"; fi
}
trap cleanup EXIT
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
# The child reports partial setup on a separate descriptor so normal output
# stays interactive and a genuine bootstrap failure retains its exit status.
/bin/bash "$payload/scripts/bootstrap.sh" --report-issues 5>"$work/issues"
