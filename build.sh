#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Trash Hoop.app"
OUT_DIR="${ROOT_DIR}/build"
APP_BUNDLE="${OUT_DIR}/${APP_NAME}"
INSTALL_TARGET=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --install-desktop)
      INSTALL_TARGET="${HOME}/Desktop/${APP_NAME}"
      shift
      ;;
    --install-apps)
      INSTALL_TARGET="/Applications/${APP_NAME}"
      shift
      ;;
    -h|--help)
      echo "Usage: ./build.sh [--install-desktop | --install-apps]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

echo "🏀 Building ${APP_NAME}..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"

cp "${ROOT_DIR}/src/Info.plist" "${APP_BUNDLE}/Contents/Info.plist"
cp "${ROOT_DIR}/src/index.html" "${APP_BUNDLE}/Contents/Resources/index.html"
cp "${ROOT_DIR}/assets/AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"

swiftc -O -swift-version 5 \
  "${ROOT_DIR}/src/main.swift" \
  -framework Cocoa \
  -framework WebKit \
  -o "${APP_BUNDLE}/Contents/MacOS/TrashHoop"

codesign --force --deep --sign - "${APP_BUNDLE}" >/dev/null 2>&1 || true
touch "${APP_BUNDLE}"

echo "✅ Built: ${APP_BUNDLE}"

if [[ -n "${INSTALL_TARGET}" ]]; then
  rm -rf "${INSTALL_TARGET}"
  cp -R "${APP_BUNDLE}" "${INSTALL_TARGET}"
  touch "${INSTALL_TARGET}"
  echo "🚀 Installed to: ${INSTALL_TARGET}"
fi
