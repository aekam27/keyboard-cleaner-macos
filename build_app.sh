#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h}"
destination="${1:-${project_dir}/dist}"
build_dir="${project_dir}/.build-app"
app_path="${destination}/Keyboard Cleaner.app"
contents_path="${app_path}/Contents"
icon_source="${project_dir}/Resources/AppIcon-1024.png"
iconset_path="${build_dir}/AppIcon.iconset"

mkdir -p "${destination}"
swift build \
  --package-path "${project_dir}" \
  --scratch-path "${build_dir}" \
  --arch arm64 \
  --arch x86_64 \
  -c release

/usr/bin/swift "${project_dir}/make_icon.swift" "${icon_source}"
if [[ -e "${iconset_path}" ]]; then
  /bin/rm -rf "${iconset_path}"
fi
mkdir -p "${iconset_path}"
/usr/bin/sips -z 16 16 "${icon_source}" --out "${iconset_path}/icon_16x16.png" >/dev/null
/usr/bin/sips -z 32 32 "${icon_source}" --out "${iconset_path}/icon_16x16@2x.png" >/dev/null
/usr/bin/sips -z 32 32 "${icon_source}" --out "${iconset_path}/icon_32x32.png" >/dev/null
/usr/bin/sips -z 64 64 "${icon_source}" --out "${iconset_path}/icon_32x32@2x.png" >/dev/null
/usr/bin/sips -z 128 128 "${icon_source}" --out "${iconset_path}/icon_128x128.png" >/dev/null
/usr/bin/sips -z 256 256 "${icon_source}" --out "${iconset_path}/icon_128x128@2x.png" >/dev/null
/usr/bin/sips -z 256 256 "${icon_source}" --out "${iconset_path}/icon_256x256.png" >/dev/null
/usr/bin/sips -z 512 512 "${icon_source}" --out "${iconset_path}/icon_256x256@2x.png" >/dev/null
/usr/bin/sips -z 512 512 "${icon_source}" --out "${iconset_path}/icon_512x512.png" >/dev/null
/usr/bin/ditto "${icon_source}" "${iconset_path}/icon_512x512@2x.png"
/usr/bin/iconutil -c icns "${iconset_path}" -o "${project_dir}/Resources/AppIcon.icns"

if [[ -e "${app_path}" ]]; then
  /bin/rm -rf "${app_path}"
fi

mkdir -p "${contents_path}/MacOS" "${contents_path}/Resources"
/usr/bin/ditto "${build_dir}/apple/Products/Release/KeyboardCleaner" "${contents_path}/MacOS/KeyboardCleaner"
/usr/bin/ditto "${project_dir}/Resources/Info.plist" "${contents_path}/Info.plist"

if [[ -f "${project_dir}/Resources/AppIcon.icns" ]]; then
  /usr/bin/ditto "${project_dir}/Resources/AppIcon.icns" "${contents_path}/Resources/AppIcon.icns"
fi

/usr/bin/codesign --force --deep --sign - "${app_path}"
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "${app_path}" "${destination}/Keyboard-Cleaner-macOS.zip"

echo "Built ${app_path}"
