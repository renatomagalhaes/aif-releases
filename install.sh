#!/usr/bin/env bash
set -euo pipefail

REPO="${AI_FRAMEWORK_GITHUB_REPO:-renatomagalhaes/aif-releases}"
BIN_NAME="${AI_FRAMEWORK_BIN_NAME:-ai-framework}"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.ai-framework/bin}"
VERSION="${VERSION:-}"

detect_os() {
  case "$(uname -s)" in
    Linux*)  echo "linux" ;;
    Darwin*) echo "darwin" ;;
    *)       echo "error: unsupported OS $(uname -s)" >&2; exit 1 ;;
  esac
}

detect_arch() {
  case "$(uname -m)" in
    x86_64|amd64)  echo "amd64" ;;
    arm64|aarch64) echo "arm64" ;;
    *)             echo "error: unsupported architecture $(uname -m)" >&2; exit 1 ;;
  esac
}

verify_sha256() {
  local checksums="$1"
  local file="$2"
  local expected actual
  expected=$(awk -v f="$file" '$2 == f || $2 == ("*" f) {print $1; exit}' "$checksums")
  if [ -z "$expected" ]; then
    echo "error: checksum entry for $file not found" >&2
    exit 1
  fi
  if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum "$file" | awk '{print $1}')
  elif command -v shasum >/dev/null 2>&1; then
    actual=$(shasum -a 256 "$file" | awk '{print $1}')
  else
    echo "error: sha256sum or shasum is required to verify download integrity" >&2
    exit 1
  fi
  if [ "$expected" != "$actual" ]; then
    echo "error: SHA-256 mismatch for $file (expected $expected, got $actual)" >&2
    exit 1
  fi
}

OS="$(detect_os)"
ARCH="$(detect_arch)"

if [ -z "$VERSION" ]; then
  VERSION=$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" \
    | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
  if [ -z "$VERSION" ]; then
    echo "error: could not resolve latest release version for ${REPO}" >&2
    exit 1
  fi
fi

VER_NO_V="${VERSION#v}"
ARCHIVE="${BIN_NAME}_${VER_NO_V}_${OS}_${ARCH}.tar.gz"
BASE_URL="https://github.com/${REPO}/releases/download/${VERSION}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Downloading ${ARCHIVE} (${VERSION})..."
curl -fsSL "${BASE_URL}/${ARCHIVE}" -o "${TMP_DIR}/${ARCHIVE}"
curl -fsSL "${BASE_URL}/checksums.txt" -o "${TMP_DIR}/checksums.txt"

(cd "$TMP_DIR" && verify_sha256 "checksums.txt" "$ARCHIVE")
tar -xzf "${TMP_DIR}/${ARCHIVE}" -C "$TMP_DIR"

mkdir -p "$INSTALL_DIR"
if [ -e "$INSTALL_DIR/aif" ] || [ -L "$INSTALL_DIR/aif" ]; then
  if [ ! -L "$INSTALL_DIR/aif" ] || [ "$(readlink "$INSTALL_DIR/aif")" != "$BIN_NAME" ]; then
    echo "error: $INSTALL_DIR/aif already exists and is not managed by this installer" >&2
    exit 1
  fi
fi
STAGED_BIN="$(mktemp "${INSTALL_DIR}/.aif-install.XXXXXX")"
trap 'rm -rf "$TMP_DIR"; rm -f "$STAGED_BIN"' EXIT
install -m 0755 "${TMP_DIR}/${BIN_NAME}" "$STAGED_BIN"
mv -f "$STAGED_BIN" "${INSTALL_DIR}/${BIN_NAME}"
if [ "$BIN_NAME" != "aif" ] && [ ! -L "$INSTALL_DIR/aif" ]; then
  ln -s "$BIN_NAME" "$INSTALL_DIR/aif"
fi

echo "Installed ${BIN_NAME} ${VERSION} to ${INSTALL_DIR}/${BIN_NAME}"
echo "Use aif to run AI Framework."
case ":${PATH}:" in
  *":${INSTALL_DIR}:"*) ;;
  *) echo "Add to your shell profile: export PATH=\"${INSTALL_DIR}:\$PATH\"" ;;
esac
