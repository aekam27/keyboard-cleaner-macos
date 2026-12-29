#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h}"
destination="${1:-$project_dir/dist}"
mkdir -p "$destination"
destination="${destination:A}"
cd "$project_dir"
stage="$(mktemp -d "$destination/.build.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT

name="Keyboard Cleaner.app"
zip="Keyboard-Cleaner-macOS.zip"
app="$stage/$name"
target="$destination/$name"
executable="$app/Contents/MacOS/KeyboardCleaner"
if [[ -L "$target" || -e "$target" ]]; then
    if [[ -L "$target" || "$(plutil -extract CFBundleIdentifier raw "$target/Contents/Info.plist" 2>/dev/null)" != "com.aekam.keyboard-cleaner" ]]; then
        echo "Unexpected app at $target. Choose a different output folder." >&2
        exit 1
    fi
fi
for file in "$zip" SHA256SUMS; do
    if [[ -L "$destination/$file" || -d "$destination/$file" ]]; then
        echo "Unexpected output path $destination/$file" >&2
        exit 1
    fi
done

xcrun swift build -c release --arch arm64 --arch x86_64
bin="$(xcrun swift build -c release --arch arm64 --arch x86_64 --show-bin-path)"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin/KeyboardCleaner" "$executable"
cp Resources/Info.plist "$app/Contents/"
cp Resources/AppIcon.icns "$app/Contents/Resources/"
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --deep --strict --verbose=2 "$app"

architectures=" $(xcrun lipo -archs "$executable") "
for arch in arm64 x86_64; do
    if [[ "$architectures" != *" $arch "* ]]; then
        echo "Missing $arch in$architectures" >&2
        exit 1
    fi
done
"$executable" --replay
ditto -c -k --sequesterRsrc --keepParent "$app" "$stage/$zip"
(cd "$stage" && shasum -a 256 "$zip" > SHA256SUMS && shasum -a 256 -c SHA256SUMS)

if [[ -e "$target" ]]; then
    mv "$target" "$stage/previous.app"
fi
mv "$app" "$target"
mv "$stage/$zip" "$stage/SHA256SUMS" "$destination/"
echo "Built $target ($architectures)"
echo "$destination/$zip"
