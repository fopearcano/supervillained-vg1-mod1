#!/bin/bash
set -euo pipefail
umask 077
work="${RUNNER_TEMP:?}/ci190"
mkdir "$work"
cd "$work"
if ! xcodebuild -version | grep -Eq '^Xcode (2[7-9]|26\.[5-9])'; then
  for x in /Applications/Xcode_27*.app /Applications/Xcode_26.5*.app; do
    if [[ -d "$x/Contents/Developer" ]]; then
      export DEVELOPER_DIR="$x/Contents/Developer"
      echo "DEVELOPER_DIR=$DEVELOPER_DIR" >> "$GITHUB_ENV"
      break
    fi
  done
fi
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-version
test "$(uname -m)" = arm64
python3 -I -c 'import subprocess as s,sys; assert sys.version_info>=(3,11); assert tuple(map(int,s.check_output(["xcrun","--sdk","iphoneos","--show-sdk-version"]).strip().split(b".")[:2]))>=(26,5)'
base=https://github.com/godotengine/godot-builds/releases/download/4.8-stable
editor=Godot_v4.8-stable_macos.arm64.zip
templates=Godot_v4.8-stable_export_templates.tpz
curl --proto '=https' -fLsS --retry 3 "$base/$editor" -o "$editor"
echo "3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826aa13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5  $editor" | shasum -a 512 -c -
curl --proto '=https' -fLsS --retry 3 "$base/$templates" -o "$templates"
echo "1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307  $templates" | shasum -a 512 -c -
unzip -qo "$editor"
tpl="$HOME/Library/Application Support/Godot/export_templates/4.8.stable"
mkdir -p "$tpl"
unzip -qjo "$templates" templates/version.txt templates/ios.zip -d "$tpl"
rm -f -- "$editor" "$templates"
"$work/Godot.app/Contents/MacOS/Godot" --headless --version
