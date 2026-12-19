#!/usr/bin/env bash
# Install the scanners verify.sh uses, at pinned versions, with a checksum
# check. Run by the host, never by hire.sh: the toolkit ships no stack and the
# installer writes no tools. A build never fetches a third-party binary; this
# script is an explicit, host-run setup step (docs/decisions/0002).
#
# usage: scripts/install-scanners.sh [--dir <path>] [--dry-run]
#
#   --dir PATH   install directory (default: $INSTALL_DIR, then $HOME/.local/bin)
#   --dry-run    print what would be installed and where; write nothing
#
# Installs the supported secret scanner (gitleaks) for Linux or macOS on x64 or
# arm64. Dependency-license checkers (go-licenses, pip-licenses, cargo-deny) are
# per-ecosystem tools installed by the host's own package manager; this script
# does not install them. Exit codes: 0 installed (or dry run), 1 error,
# 2 usage.
set -uo pipefail

usage() {
  printf 'usage: %s [--dir <path>] [--dry-run]\n\n' "$0"
  printf 'Installs pinned scanners (gitleaks) with a checksum check. Run by the host.\n'
}

install_dir="${INSTALL_DIR:-$HOME/.local/bin}"
dry_run=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --dir)
      [ "$#" -ge 2 ] || { printf 'error: --dir needs a path\n' >&2; exit 2; }
      install_dir="$2"
      shift 2
      ;;
    --dir=*)
      install_dir="${1#--dir=}"
      shift
      ;;
    --dry-run)
      dry_run=1
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'error: unknown argument: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

GITLEAKS_VERSION="${GITLEAKS_VERSION:-8.30.1}"

os="$(uname -s 2>/dev/null || true)"
arch="$(uname -m 2>/dev/null || true)"
case "$os" in
  Linux) os_name=linux ;;
  Darwin) os_name=darwin ;;
  *)
    printf 'error: unsupported operating system for the pinned scanners: %s\n' "${os:-unknown}" >&2
    printf 'Supported platforms: Linux and macOS on x64 or arm64.\n' >&2
    exit 1
    ;;
esac
case "$arch" in
  x86_64 | amd64) arch_name=x64 ;;
  arm64 | aarch64) arch_name=arm64 ;;
  *)
    printf 'error: unsupported architecture for the pinned scanners: %s\n' "${arch:-unknown}" >&2
    printf 'Supported platforms: Linux and macOS on x64 or arm64.\n' >&2
    exit 1
    ;;
esac

platform="${os_name}_${arch_name}"
archive="gitleaks_${GITLEAKS_VERSION}_${platform}.tar.gz"
base_url="https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}"

if [ "$dry_run" -eq 1 ]; then
  printf 'dry run: would install gitleaks %s (%s) to %s/gitleaks\n' \
    "$GITLEAKS_VERSION" "$platform" "$install_dir"
  printf '  from %s/%s (checksum from %s/gitleaks_%s_checksums.txt)\n' \
    "$base_url" "$archive" "$base_url" "$GITLEAKS_VERSION"
  exit 0
fi

fetch() { # fetch <url> <dest>
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL -o "$2" "$1"
  elif command -v wget >/dev/null 2>&1; then
    wget -q -O "$2" "$1"
  else
    printf 'error: neither curl nor wget is available to download gitleaks\n' >&2
    return 1
  fi
}

verify_checksum() { # verify_checksum <dir> <archive-name> <checksums-file>
  local dir="$1" name="$2" sums="$3"
  if command -v sha256sum >/dev/null 2>&1; then
    (cd "$dir" && grep -F " $name" "$sums" | sha256sum -c -)
  elif command -v shasum >/dev/null 2>&1; then
    (cd "$dir" && grep -F " $name" "$sums" | shasum -a 256 -c -)
  else
    printf 'error: neither sha256sum nor shasum is available to verify the checksum\n' >&2
    return 1
  fi
}

tmp="$(mktemp -d)" || {
  printf 'error: could not create a temporary directory\n' >&2
  exit 1
}
trap 'rm -rf "$tmp"' EXIT

printf 'installing gitleaks %s (%s)...\n' "$GITLEAKS_VERSION" "$platform"
fetch "${base_url}/${archive}" "$tmp/$archive" || exit 1
fetch "${base_url}/gitleaks_${GITLEAKS_VERSION}_checksums.txt" "$tmp/checksums.txt" || exit 1
if ! verify_checksum "$tmp" "$archive" "$tmp/checksums.txt"; then
  printf 'error: checksum verification failed for %s\n' "$archive" >&2
  exit 1
fi
tar -xzf "$tmp/$archive" -C "$tmp" gitleaks || {
  printf 'error: could not extract gitleaks from %s\n' "$archive" >&2
  exit 1
}
mkdir -p "$install_dir" || {
  printf 'error: could not create %s\n' "$install_dir" >&2
  exit 1
}
cp "$tmp/gitleaks" "$install_dir/gitleaks" || {
  printf 'error: could not write %s/gitleaks\n' "$install_dir" >&2
  printf 'Check permissions or pass --dir <writable path>.\n' >&2
  exit 1
}
chmod 0755 "$install_dir/gitleaks" || exit 1

printf 'installed %s/gitleaks\n' "$install_dir"
case ":$PATH:" in
  *":$install_dir:"*) ;;
  *)
    printf 'note: %s is not on PATH; add it before running ./scripts/verify.sh\n' "$install_dir"
    ;;
esac
