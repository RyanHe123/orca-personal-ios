#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != Darwin ]]; then
  echo 'Unsigned iOS compilation requires macOS and Xcode.' >&2
  exit 1
fi
if [[ "${ORCA_PERSONAL_BUILD:-}" != 1 ]]; then
  echo 'Set ORCA_PERSONAL_BUILD=1 before prebuild and compilation.' >&2
  exit 1
fi

cd "$(dirname "$0")/.."
shopt -s nullglob
workspaces=(ios/*.xcworkspace)
if [[ ${#workspaces[@]} != 1 ]]; then
  echo 'Expected one generated iOS workspace. Run Expo prebuild and pod install first.' >&2
  exit 1
fi
workspace="${workspaces[0]}"
scheme="$(basename "$workspace" .xcworkspace)"
build_dir="$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/orca-personal-ios.XXXXXX")"
xcodebuild -list -json -workspace "$workspace" > "$build_dir/workspace.json"
node - "$build_dir/workspace.json" "$scheme" <<'NODE'
const fs = require('node:fs')
const workspace = JSON.parse(fs.readFileSync(process.argv[2], 'utf8')).workspace
if (!workspace?.schemes?.includes(process.argv[3])) {
  throw new Error(`Generated application scheme not found: ${process.argv[3]}`)
}
NODE

xcodebuild \
  -workspace "$workspace" \
  -scheme "$scheme" \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$build_dir/DerivedData" \
  -jobs 2 \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY= \
  ARCHS=arm64 \
  build

apps=("$build_dir"/DerivedData/Build/Products/Release-iphoneos/*.app)
if [[ ${#apps[@]} != 1 ]]; then
  echo 'Expected one Release iPhone application.' >&2
  exit 1
fi
app="${apps[0]}"
plist="$app/Info.plist"
bundle_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")"
platform="$(/usr/libexec/PlistBuddy -c 'Print :DTPlatformName' "$plist")"
executable="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")"
[[ "$bundle_id" == cn.ryanbox.orca.personal ]]
[[ "$platform" == iphoneos ]]
[[ "$(lipo -archs "$app/$executable")" == arm64 ]]
[[ -s "$app/main.jsbundle" ]]

mkdir -p "$build_dir/Payload" build/personal-ios
ditto "$app" "$build_dir/Payload/$(basename "$app")"
ditto -c -k --keepParent "$build_dir/Payload" build/personal-ios/OrcaPersonal-unsigned.ipa
(
  cd build/personal-ios
  shasum -a 256 OrcaPersonal-unsigned.ipa > SHA256SUMS
)
echo 'Created build/personal-ios/OrcaPersonal-unsigned.ipa; re-sign before installing on iPhone.'
