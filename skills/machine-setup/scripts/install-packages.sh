#!/usr/bin/env bash
# Installs the machine-setup packages on macOS. Safe to re-run: installed packages are skipped.
# Linux support is planned: add a packages list and a branch below.
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"

case "$(uname -s)" in
  Darwin)
    if ! command -v brew >/dev/null 2>&1; then
      echo "==> Installing Homebrew"
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
      eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /usr/local/bin/brew shellenv)"
    fi
    echo "==> Installing packages from Brewfile"
    # --adopt: apps already installed outside Homebrew (e.g. Chrome) are taken over instead of failing.
    HOMEBREW_CASK_OPTS="--adopt" brew bundle --file="$here/packages/Brewfile"
    ;;
  Linux)
    echo "Linux is not supported yet: add packages/<distro> and a branch in $0." >&2
    exit 2
    ;;
  *)
    echo "Unsupported OS: $(uname -s). On Windows run scripts/install-packages.ps1." >&2
    exit 2
    ;;
esac

if ! command -v claude >/dev/null 2>&1; then
  echo "==> Installing Claude Code"
  curl -fsSL https://claude.ai/install.sh | bash
fi

echo "==> Packages done"
