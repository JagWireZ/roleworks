#!/usr/bin/env bash
# Roleworks CI adapter snippet for a generic shell runner (Buildkite, Jenkins,
# Azure DevOps, CodeBuild, a cron job or a plain runner).
#
# Host-owned reference material: copy it into the host's CI configuration or
# repository and call it from the runner, e.g.
#   bash ci/verify.sh
# It is never run from the crew folder, and this repository ships no pipeline
# (docs/decisions/0016). Pair it with docs/branch-protection.md so a failing run
# actually blocks the merge.
#
# Assumes a Linux x86_64 agent with bash, git and curl or wget (Windows agents
# need Git Bash or WSL). Installs the pinned gitleaks into a local tools folder
# on PATH, then runs the single gate in strict mode.
set -euo pipefail

GITLEAKS_VERSION="${GITLEAKS_VERSION:-8.30.1}"
TOOLS_DIR="${TOOLS_DIR:-$PWD/.ci-tools}"

fetch() { # fetch <url> <dest>
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL -o "$2" "$1"
  elif command -v wget >/dev/null 2>&1; then
    wget -q -O "$2" "$1"
  else
    printf 'error: neither curl nor wget is available to install gitleaks\n' >&2
    exit 1
  fi
}

if ! command -v gitleaks >/dev/null 2>&1; then
  base="https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}"
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  fetch "${base}/gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz" "$tmp/gitleaks.tar.gz"
  fetch "${base}/gitleaks_${GITLEAKS_VERSION}_checksums.txt" "$tmp/checksums.txt"
  (cd "$tmp" && grep "gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz" checksums.txt | sha256sum -c -)
  mkdir -p "$TOOLS_DIR"
  tar -xzf "$tmp/gitleaks.tar.gz" -C "$TOOLS_DIR" gitleaks
  chmod 0755 "$TOOLS_DIR/gitleaks"
  PATH="$TOOLS_DIR:$PATH"
  export PATH
fi

REQUIRE_TOOLING=1
REQUIRE_SCANNERS=1
export REQUIRE_TOOLING REQUIRE_SCANNERS

bash ./scripts/verify.sh
