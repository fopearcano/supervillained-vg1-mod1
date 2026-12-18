#!/usr/bin/env bash
# npm run godot:web | godot:web:greenzone | godot:apk | godot:apk:greenzone | godot:release | godot:release:greenzone |
# godot:ios: the export presets (README, D10) into build/.
#   web            preset "Web"                       -> build/web/index.html (+ .wasm, .pck, .js; phase 17: the PWA's
#                                                        index.manifest.json, index.service.worker.js, index.offline.html)
#   web-greenzone  preset "Web Green Zone"            -> build/web-greenzone/index.html (the test edition, phase 06; the PWA)
#   apk            preset "Android" (debug)           -> build/apk/SUPERVILLAINED-godot-debug.apk
#   apk-greenzone  preset "Android Green Zone" (debug) -> build/apk/SUPERVILLAINED-godot-greenzone-debug.apk (phase 06)
#   release        preset "Android Release"           -> build/apk/SUPERVILLAINED-godot-release.apk (phase 17: both ABIs)
#   release-greenzone  preset "Android Green Zone Release" -> build/apk/SUPERVILLAINED-godot-greenzone-release.apk (17)
#   ios            preset "iOS" (release, the Xcode project only) -> build/ios/SUPERVILLAINED.xcodeproj and
#                  build/ios/SUPERVILLAINED/ (the .pck, the icons, Info.plist); building it needs a Mac:
#                  .github/workflows/ios.yml does the same export on GitHub's macOS runner, then xcodebuild (phase 17)
# The Green Zone presets carry the feature `greenzone` and the filters scripts/godot/edition_filter.py writes (checked
# fresh first: a stale filter would ship the wrong files). Every export checks first that the presets carry the
# version of scripts/godot/version.json (scripts/godot/app_version.py --check: one version for every app).
# Every APK is signed with the port's one key, godot/keystores/port-debug.keystore (alias androiddebugkey,
# password android: a debug key, not a secret), passed through Godot's GODOT_ANDROID_KEYSTORE_* variables; no
# path or password is in export_presets.cfg. The art is synced first, so an export never ships stale art.
set -euo pipefail
cd "$(dirname "$0")/../.."
TARGET="${1:-}"
GODOT_VER="${GODOT_VER:-4.8}"
KS="$PWD/godot/keystores/port-debug.keystore"
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$KS" GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KS" GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android

preset_exists() { grep -q "^name=\"$1\"$" godot/export_presets.cfg; }
sdk_path() {  # the Android SDK setup.sh wrote into Godot's editor settings
  sed -n 's/^export\/android\/android_sdk_path = "\(.*\)"/\1/p' "$HOME/.config/godot/editor_settings-$GODOT_VER.tres"
}
export_preset() {  # mode, preset, output (absolute)[, what the export makes when it is not the output: the iOS project]
  local mode="$1" preset="$2" out="$3" made="${4:-$3}" log
  preset_exists "$preset" || { echo "export: no preset \"$preset\" in godot/export_presets.cfg"; exit 1; }
  mkdir -p "$(dirname "$out")"; rm -f "$out"
  log="$PWD/build/export-$(basename "$out").log"
  python3 -I scripts/godot/app_version.py --check >/dev/null || { python3 -I scripts/godot/app_version.py --check; exit 1; }
  python3 -I scripts/godot/sync_art.py | tail -1
  if ! timeout 900 godot --headless --path godot "--export-$mode" "$preset" "$out" >"$log" 2>&1 || [ ! -e "$made" ]; then
    tail -30 "$log"; echo "export: \"$preset\" failed (log: ${log#"$PWD"/})"; exit 1
  fi
  grep -E "^(ERROR|WARNING)" "$log" | grep -v "Could not set V-Sync" | head -10 || true
  echo "export: $preset -> ${made#"$PWD"/} ($(du -sh "$made" | cut -f1))"
}
check_apk() {  # the signature and the badging, as SETUP.md section 5 shows them (every APK: the port key's digest)
  local apk="$1" sdk out; sdk="$(sdk_path)"
  if ! out=$("$sdk/build-tools/36.1.0/apksigner" verify --verbose --print-certs "$apk" 2>&1); then
    echo "$out" | grep -v "^Picked up"; echo "export: apksigner refuses $apk"; exit 1
  fi
  grep -E "^Verifies|^Verified using v2|Signer #1 certificate (DN|SHA-256)" <<<"$out"
  # The signer must be the port's key (the fallback key setup.sh gives the editor would verify too, and the phone
  # would then refuse to update the app): its certificate's digest, read from the committed keystore.
  local got want java
  got=$(sed -n 's/^Signer #1 certificate SHA-256 digest: //p' <<<"$out")
  java=$(sed -n 's/^export\/android\/java_sdk_path = "\(.*\)"/\1/p' "$HOME/.config/godot/editor_settings-$GODOT_VER.tres")
  want=$("${java:-/usr}/bin/keytool" -exportcert -keystore "$KS" -alias androiddebugkey -storepass android 2>/dev/null \
    | sha256sum | cut -d' ' -f1)
  if [ -z "$got" ] || [ "$got" != "$want" ]; then
    echo "export: $apk is not signed with godot/keystores/port-debug.keystore (signer $got, the port key $want)"; exit 1
  fi
  echo "Signer is the port key: yes"
  out=$("$sdk/build-tools/36.1.0/aapt2" dump badging "$apk" 2>/dev/null)
  grep -E "^package|SdkVersion|native-code" <<<"$out" | cut -c1-160
}

edition_fresh() { python3 -I scripts/godot/edition_filter.py --check || exit 1; }
web_fresh() {  # folder: a web export's own folder, emptied first (files of an earlier export must not pass for this one's)
  rm -rf "${1:?}"; mkdir -p "$1"
}
web_files() {  # folder: the files a web export must have, the PWA's too (phase 17)
  for f in index.html index.wasm index.pck index.js index.manifest.json index.service.worker.js index.offline.html; do
    [ -s "$1/$f" ] || { echo "export: no ${1#"$PWD"/}/$f"; exit 1; }
  done
}

case "$TARGET" in
  web)
    web_fresh "$PWD/build/web"
    export_preset release "Web" "$PWD/build/web/index.html"
    web_files "$PWD/build/web"
    ;;
  web-debug)
    # The full game's web build as a debug export (phase 10): the DEBUG menu behind the title (F2), for the web smoke's
    # band case (npm run godot:websmoke -- --band); never published.
    web_fresh "$PWD/build/web-debug"
    export_preset debug "Web" "$PWD/build/web-debug/index.html"
    web_files "$PWD/build/web-debug"
    ;;
  web-greenzone)
    edition_fresh
    web_fresh "$PWD/build/web-greenzone"
    export_preset release "Web Green Zone" "$PWD/build/web-greenzone/index.html"
    web_files "$PWD/build/web-greenzone"
    ;;
  apk)
    export_preset debug "Android" "$PWD/build/apk/SUPERVILLAINED-godot-debug.apk"
    check_apk "$PWD/build/apk/SUPERVILLAINED-godot-debug.apk"
    ;;
  apk-greenzone)
    edition_fresh
    export_preset debug "Android Green Zone" "$PWD/build/apk/SUPERVILLAINED-godot-greenzone-debug.apk"
    check_apk "$PWD/build/apk/SUPERVILLAINED-godot-greenzone-debug.apk"
    ;;
  release)
    export_preset release "Android Release" "$PWD/build/apk/SUPERVILLAINED-godot-release.apk"
    check_apk "$PWD/build/apk/SUPERVILLAINED-godot-release.apk"
    ;;
  release-greenzone)
    edition_fresh
    export_preset release "Android Green Zone Release" "$PWD/build/apk/SUPERVILLAINED-godot-greenzone-release.apk"
    check_apk "$PWD/build/apk/SUPERVILLAINED-godot-greenzone-release.apk"
    ;;
  ios)
    # Godot exports the Xcode project on any system with export_project_only on (on Linux it warns that the .ipa can
    # only be built on macOS); the folder is emptied first (the preset deletes old export files too).
    rm -rf "$PWD/build/ios"
    export_preset release "iOS" "$PWD/build/ios/SUPERVILLAINED.ipa" "$PWD/build/ios/SUPERVILLAINED.xcodeproj"
    [ -s build/ios/SUPERVILLAINED.pck ] || { echo "export: no build/ios/SUPERVILLAINED.pck"; exit 1; }
    echo "export: the Xcode project in build/ios/ ($(du -sh build/ios | cut -f1)); xcodebuild on a Mac builds it"
    ;;
  *) echo "usage: scripts/godot/export.sh web|web-debug|web-greenzone|apk|apk-greenzone|release|release-greenzone|ios"; exit 2 ;;
esac
