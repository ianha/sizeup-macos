#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="SizeUp"
BUNDLE_DIR="build/${APP_NAME}.app"
CONTENTS_DIR="${BUNDLE_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"

echo "🔨 Building ${APP_NAME} for Apple Silicon (arm64)..."
swift build -c release --arch arm64

echo "📦 Assembling ${BUNDLE_DIR}..."
rm -rf "build"
mkdir -p "${MACOS_DIR}" "${RESOURCES_DIR}"

# Copy binary
cp ".build/arm64-apple-macosx/release/${APP_NAME}" "${MACOS_DIR}/${APP_NAME}"
chmod +x "${MACOS_DIR}/${APP_NAME}"

# Copy Info.plist
cp "Info.plist" "${CONTENTS_DIR}/Info.plist"

# Generate AppIcon.icns if needed
echo "🎨 Generating App Icon..."
swift scripts/generate_icon.swift
if command -v iconutil >/dev/null 2>&1; then
    iconutil -c icns AppIcon.iconset -o "${RESOURCES_DIR}/AppIcon.icns"
    rm -rf AppIcon.iconset
fi

# Code-sign bundle with ad-hoc signature, designated requirement, and entitlements
echo "🔏 Code-signing ${APP_NAME}.app..."
codesign --force --deep --sign - \
    --identifier "com.sizeup.macos" \
    --entitlements "Entitlements.plist" \
    "${BUNDLE_DIR}"

echo "✅ Successfully built and signed: ${BUNDLE_DIR}"
echo ""
echo "To run:"
echo "  open ${BUNDLE_DIR}"
echo ""
echo "If macOS permissions need to be refreshed after rebuilding, run:"
echo "  tccutil reset Accessibility com.sizeup.macos"
