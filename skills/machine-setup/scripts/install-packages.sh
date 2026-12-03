#!/usr/bin/env bash
# Installs the machine-setup packages on macOS. Safe to re-run: installed packages are skipped.
# Linux support is planned: add a packages list and a branch below.
#
# Usage: install-packages.sh [--plan] [--skip name1,name2]
#   --plan  print one line per item, "<status><TAB><name><TAB><kind>", and install nothing.
#           status: installed | install | adopt (app present outside Homebrew; Homebrew takes it over)
#   --skip  comma-separated Brewfile names to leave out of this run
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
plan=0
skip=""
while [ $# -gt 0 ]; do
  case "$1" in
    --plan) plan=1 ;;
    --skip) skip=",$2,"; shift ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

case "$(uname -s)" in
  Darwin) ;;
  Linux) echo "Linux is not supported yet: add packages/<distro> and a branch in $0." >&2; exit 2 ;;
  *) echo "Unsupported OS: $(uname -s). On Windows run scripts/install-packages.ps1." >&2; exit 2 ;;
esac

brewfile="$here/packages/Brewfile"
has_brew=0
command -v brew >/dev/null 2>&1 && has_brew=1

# Brewfile entries as "<kind> <name>", e.g. "cask obsidian".
entries() { sed -nE 's/^(brew|cask) "([^"]+)".*/\1 \2/p' "$brewfile"; }

cask_app() {  # the .app a cask installs, e.g. "Google Chrome.app"
  osascript -l JavaScript -e 'function run(a){const c=JSON.parse(a[0]).casks[0];const x=c.artifacts.find(x=>x.app);return x?x.app[0]:""}' \
    "$(brew info --cask --json=v2 "$1")" 2>/dev/null || true
}

status_of() {  # <kind> <name>
  [ $has_brew = 1 ] || { echo install; return; }
  if [ "$1" = brew ]; then
    brew list --formula "$2" >/dev/null 2>&1 && echo installed || echo install
  elif brew list --cask "$2" >/dev/null 2>&1; then
    echo installed
  else
    app="$(cask_app "$2")"
    [ -n "$app" ] && [ -d "/Applications/$app" ] && echo adopt || echo install
  fi
}

if [ $plan = 1 ]; then
  [ $has_brew = 1 ] && printf 'installed\tHomebrew\tpackage manager\n' || printf 'install\tHomebrew\tpackage manager\n'
  entries | while read -r kind name; do
    case "$skip" in *",$name,"*) continue ;; esac
    printf '%s\t%s\t%s\n' "$(status_of "$kind" "$name")" "$name" "$([ "$kind" = cask ] && echo app || echo cli)"
  done
  command -v claude >/dev/null 2>&1 && printf 'installed\tClaude Code\tcli\n' || printf 'install\tClaude Code\tcli\n'
  exit 0
fi

if [ $has_brew = 0 ]; then
  echo "==> Installing Homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /usr/local/bin/brew shellenv)"
fi

# Brewfile minus skipped entries.
run_file="$(mktemp)"
trap 'rm -f "$run_file"' EXIT
while IFS= read -r line; do
  name="$(printf '%s' "$line" | sed -nE 's/^(brew|cask) "([^"]+)".*/\2/p')"
  if [ -n "$name" ]; then case "$skip" in *",$name,"*) echo "==> Skipping $name" >&2; continue ;; esac; fi
  printf '%s\n' "$line"
done < "$brewfile" > "$run_file"

echo "==> Installing packages from Brewfile"
# --adopt: apps already installed outside Homebrew (e.g. Chrome) are taken over instead of failing.
HOMEBREW_CASK_OPTS="--adopt" brew bundle --file="$run_file"

if ! command -v claude >/dev/null 2>&1; then
  echo "==> Installing Claude Code"
  curl -fsSL https://claude.ai/install.sh | bash
fi

echo "==> Packages done"
