#!/bin/sh
# One-command installer for anytok CLI & MCP Server (Linux & macOS, x86_64 & ARM64)
# Usage: curl -fsSL https://raw.githubusercontent.com/tidert/anytok/main/install.sh | sh
set -eu

REPO="tidert/anytok"
VERSION="${ANYTOK_VERSION:-latest}"

OS="$(uname -s)"
ARCH="$(uname -m)"

case "$OS" in
  Linux)  OS_SLUG="linux" ;;
  Darwin) OS_SLUG="macos" ;;
  *)
    echo "Error: unsupported OS '$OS'. For Windows, run in PowerShell:" >&2
    echo "  irm https://raw.githubusercontent.com/tidert/anytok/main/install.ps1 | iex" >&2
    exit 1
    ;;
esac

case "$ARCH" in
  x86_64|amd64)   ARCH_SLUG="x86_64" ;;
  aarch64|arm64)  ARCH_SLUG="aarch64" ;;
  *)
    echo "Error: unsupported CPU architecture '$ARCH'." >&2
    exit 1
    ;;
esac

if [ "$OS_SLUG" = "macos" ] && [ "$ARCH_SLUG" = "aarch64" ]; then
  ASSET="anytok-macos-arm64"
else
  ASSET="anytok-${OS_SLUG}-${ARCH_SLUG}"
fi

if [ "$VERSION" = "latest" ]; then
  BASE_URL="https://github.com/${REPO}/releases/latest/download"
else
  case "$VERSION" in
    v*) TAG="$VERSION" ;;
    *)  TAG="v$VERSION" ;;
  esac
  BASE_URL="https://github.com/${REPO}/releases/download/${TAG}"
fi

if [ -n "${ANYTOK_INSTALL_DIR:-}" ]; then
  INSTALL_DIR="$ANYTOK_INSTALL_DIR"
elif [ "$(id -u)" = "0" ] && [ -w "/usr/local/bin" ]; then
  INSTALL_DIR="/usr/local/bin"
else
  INSTALL_DIR="${HOME}/.local/bin"
fi

TMP_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT INT TERM

echo "Downloading ${ASSET} from ${BASE_URL}..."
if command -v curl >/dev/null 2>&1; then
  curl -fsSL "${BASE_URL}/${ASSET}" -o "${TMP_DIR}/${ASSET}"
  curl -fsSL "${BASE_URL}/SHA256SUMS.txt" -o "${TMP_DIR}/SHA256SUMS.txt" 2>/dev/null || true
elif command -v wget >/dev/null 2>&1; then
  wget -qO "${TMP_DIR}/${ASSET}" "${BASE_URL}/${ASSET}"
  wget -qO "${TMP_DIR}/SHA256SUMS.txt" "${BASE_URL}/SHA256SUMS.txt" 2>/dev/null || true
else
  echo "Error: curl or wget is required." >&2
  exit 1
fi

if [ -s "${TMP_DIR}/SHA256SUMS.txt" ]; then
  EXPECTED="$(awk -v a="$ASSET" '$2 == a || $2 == ("*" a) { print $1; exit }' "${TMP_DIR}/SHA256SUMS.txt")"
  if [ -n "$EXPECTED" ]; then
    if command -v sha256sum >/dev/null 2>&1; then
      ACTUAL="$(sha256sum "${TMP_DIR}/${ASSET}" | awk '{ print $1 }')"
    elif command -v shasum >/dev/null 2>&1; then
      ACTUAL="$(shasum -a 256 "${TMP_DIR}/${ASSET}" | awk '{ print $1 }')"
    else
      ACTUAL="$EXPECTED"
    fi
    if [ "$ACTUAL" != "$EXPECTED" ]; then
      echo "Error: SHA-256 checksum mismatch for ${ASSET}!" >&2
      echo "  expected: ${EXPECTED}" >&2
      echo "  actual:   ${ACTUAL}" >&2
      exit 1
    fi
  fi
fi

mkdir -p "$INSTALL_DIR"
chmod +x "${TMP_DIR}/${ASSET}"
mv "${TMP_DIR}/${ASSET}" "${INSTALL_DIR}/anytok"

echo "Installed anytok to ${INSTALL_DIR}/anytok"
"${INSTALL_DIR}/anytok" --version 2>/dev/null || true

case ":${PATH}:" in
  *":${INSTALL_DIR}:"*) ;;
  *)
    echo ""
    echo "Add ${INSTALL_DIR} to your PATH if not already present:"
    echo "  export PATH=\"${INSTALL_DIR}:\$PATH\""
    ;;
esac
