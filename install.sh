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

case "$INSTALL_DIR" in
  *:*|*$'\n'*|*$'\r'*) echo "error: invalid PATH directory" >&2; exit 1 ;;
  /*) ;;
  *) INSTALL_DIR="$PWD/$INSTALL_DIR" ;;
esac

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

# The installer runs under bash even when the user's terminal is zsh.
# Quote the path as shell data, including spaces, quotes and dollar signs.
quoted_dir="'$(printf '%s' "$INSTALL_DIR" | sed "s/'/'\\\\''/g")'"
path_export="export PATH=$quoted_dir:\"\$PATH\""

add_profile() {
  local profile="$1"
  if [ -L "$profile" ] && [ ! -f "$profile" ]; then
    return 1
  fi
  if [ -e "$profile" ]; then
    [ -f "$profile" ] && [ -r "$profile" ] || return 1
    if grep -Fqx "  *) $path_export ;;" "$profile"; then
      return 0
    fi
  fi
  # Guard at shell startup too, since a login profile may source .bashrc.
  printf '\n# AI Framework (aif)\ncase ":${PATH}:" in\n  *:%s:*) ;;\n  *) %s ;;\nesac\n' \
    "$quoted_dir" "$path_export" >> "$profile" || return 1
  printf 'PATH configurado em %s\n' "$profile"
}

configure_path() {
  local shell_name="${SHELL:-}" login_file candidate
  if [ "${AIF_NO_MODIFY_PATH:-0}" = 1 ] || [ -n "${CI:-}" ]; then
    return 1
  fi
  case "${shell_name##*/}" in
    zsh)
      local zd="${ZDOTDIR:-$HOME}"
      [[ "$zd" = /* ]] && [ -d "$zd" ] || return 1
      add_profile "$zd/.zshrc" || return 1
      ;;
    bash)
      add_profile "$HOME/.bashrc" || return 1
      login_file="$HOME/.profile"
      for candidate in .bash_profile .bash_login .profile; do
        if [ -f "$HOME/$candidate" ] && [ -r "$HOME/$candidate" ]; then
          login_file="$HOME/$candidate"
          break
        fi
      done
      add_profile "$login_file" || return 1
      ;;
    *) return 1 ;;
  esac
}

if configure_path; then
  echo "Abra um novo terminal e confira com aif version."
  printf 'Para usar nesta sessão, execute: %s\n' "$path_export"
else
  printf 'Configuração automática do PATH desativada ou indisponível. Adicione %s ao PATH do usuário.\n' "$INSTALL_DIR"
  printf 'Em Bash ou Zsh: %s\n' "$path_export"
fi
