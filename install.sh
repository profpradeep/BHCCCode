#!/bin/bash
# Generated for Bash 3.2 or newer. Run from a terminal to keep prompts interactive.
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }
product='BHCC Code'
command_name='bhcc-code'
# Sourced by the extracted installer and embedded in the download installer.
start_install_log() {
  if ! command -v tee >/dev/null || ! install_log_dir=$(mktemp -d "${TMPDIR:-/tmp}/hatch-log.XXXXXXXX"); then
    echo 'Cannot save the installation log. Please save any terminal errors.' >&2
    return
  fi
  install_log_file="$install_log_dir/$1-Install-$(date +%Y%m%d-%H%M%S)-$$.log"
  (umask 077; : > "$install_log_file")
  [[ -t 1 ]] && export HATCH_INSTALL_TERMINAL=1
  exec 7>&1 8>&2
  exec > >(tee -a "$install_log_file" >&7; : > "$install_log_dir/out") \
      2> >(tee -a "$install_log_file" >&8; : > "$install_log_dir/err")
  trap 'finish_install_log "$?"' EXIT
}

finish_install_log() {
  local desktop="$HOME/Desktop" dir destination attempt
  if [[ "$1" != 0 && "$1" != 130 ]]; then echo "Installer exit code: $1"; fi
  exec 1>&7 2>&8 7>&- 8>&-
  # Bash 3.2 cannot wait on process substitution PIDs. Drain both streams
  # before moving across volumes, without hanging on inherited descriptors.
  for ((attempt=0; attempt<100; attempt++)); do
    [[ -f "$install_log_dir/out" && -f "$install_log_dir/err" ]] && break
    sleep 0.02
  done
  rm -f -- "$install_log_dir/out" "$install_log_dir/err"
  if [[ ( "$1" == 0 || "$1" == 130 ) && "${install_issues:-0}" == 0 ]]; then
    rm -f -- "$install_log_file" || echo "Could not remove temporary installation log: $install_log_file" >&2
    rmdir "$install_log_dir" 2>/dev/null || true
    return
  fi
  if command -v xdg-user-dir >/dev/null; then
    desktop="$(xdg-user-dir DESKTOP 2>/dev/null || printf '%s' "$desktop")"
  fi
  for dir in "$desktop" "$HOME"; do
    [[ -d "$dir" ]] || continue
    destination="$dir/${install_log_file##*/}"
    if mv -n -- "$install_log_file" "$destination" 2>/dev/null && [[ ! -e "$install_log_file" ]]; then
      install_log_file="$destination"
      rmdir "$install_log_dir" 2>/dev/null || true
      break
    fi
  done
  echo "Please email the installation log to your instructor."
  echo "Review the log for private information before attaching it."
  echo "$install_log_file"
}

install_log_file=''
install_issues=0
if [[ $# == 0 ]]; then start_install_log 'BHCC-Code'; fi
case "$(uname -s)" in
  Darwin) platform=macOS; file='BHCC-Code-macOS.tar.gz'; url='https://raw.githubusercontent.com/profpradeep/BHCCCode/main/artifacts/BHCC-Code-macOS.tar.gz'; expected='589a29134ff721d9bae72b07a7f9c3a64ea3018166f5583a60a9c40f5bc8cb32' ;;
  Linux) platform=Linux; file='BHCC-Code-Linux.tar.gz'; url='https://raw.githubusercontent.com/profpradeep/BHCCCode/main/artifacts/BHCC-Code-Linux.tar.gz'; expected='63d222115dfa2f0dbcfe53a58ee902c1b396bf5b496fc6204577146f5ac79877' ;;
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
