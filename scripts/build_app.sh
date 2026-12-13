#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
info="Sources/MenuAnywhere/App/AppInfo.swift"
name=$(sed -n 's/.*static let name = "\([^"]*\)".*/\1/p' "$info")
identifier=$(sed -n 's/.*static let bundleID = "\([^"]*\)".*/\1/p' "$info")
version=${MENUANYWHERE_VERSION:-1.0}
app="$root/dist/$name.app"
stage=$(mktemp -d "$root/.build-app.XXXXXX")
trap 'rm -rf "$stage"' EXIT
build() {
    if [[ "${MENUANYWHERE_SWIFTPM_DISABLE_SANDBOX:-0}" == 1 ]]; then
        swift build --disable-sandbox -debug-info-format none "$@"
    else
        swift build "$@"
    fi
}
for arch in arm64 x86_64; do
    triple="$arch-apple-macosx13.0"
    build -c release --triple "$triple" >&2
    bin=$(build -c release --triple "$triple" --show-bin-path)
    cp "$bin/MenuAnywhere" "$stage/$arch"
done
bundle="$stage/$name.app"
mkdir -p "$bundle/Contents/"{MacOS,Resources}
lipo -create "$stage/arm64" "$stage/x86_64" -output "$bundle/Contents/MacOS/MenuAnywhere"
swift scripts/generate_icon.swift "$bundle/Contents/Resources/AppIcon.icns"
plist="$bundle/Contents/Info.plist"
plutil -create xml1 "$plist"
plutil -insert CFBundleIdentifier -string "$identifier" "$plist"
plutil -insert CFBundleName -string "$name" "$plist"
plutil -insert CFBundleDisplayName -string "$name" "$plist"
plutil -insert CFBundleExecutable -string MenuAnywhere "$plist"
plutil -insert CFBundleIconFile -string AppIcon.icns "$plist"
plutil -insert CFBundlePackageType -string APPL "$plist"
plutil -insert CFBundleShortVersionString -string "$version" "$plist"
plutil -insert CFBundleVersion -string 1 "$plist"
plutil -insert LSMinimumSystemVersion -string 13.0 "$plist"
plutil -insert LSUIElement -bool YES "$plist"
plutil -insert NSAccessibilityUsageDescription -string "$name uses Accessibility to present and run app menu commands." "$plist"
if [[ -n "${MENUANYWHERE_UPDATE_FEED:-}" ]]; then
    plutil -insert UpdateFeedURL -string "$MENUANYWHERE_UPDATE_FEED" "$plist"
fi
codesign --force --sign - --options runtime "$bundle"
codesign --verify --strict "$bundle"
mkdir -p "$root/dist"
if [[ -d "$app" ]] && diff -qr "$app" "$bundle" >/dev/null; then
    printf '%s\n' "$app"
    exit
fi
if [[ -d "$app" ]]; then mv "$app" "$stage/previous.app"; fi
if ! mv "$bundle" "$app"; then
    if [[ -d "$stage/previous.app" ]]; then mv "$stage/previous.app" "$app"; fi
    exit 1
fi
printf '%s\n' "$app"
