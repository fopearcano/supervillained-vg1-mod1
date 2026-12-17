#!/usr/bin/env bash
# npm run godot:web | godot:web:greenzone | godot:apk | godot:apk:greenzone | godot:release: the export presets (README,
# D10) into build/.
#   web            preset "Web"                       -> build/web/index.html (+ .wasm, .pck, .js)
#   web-greenzone  preset "Web Green Zone"            -> build/web-greenzone/index.html (the test edition, phase 06)
#   apk            preset "Android" (debug)           -> build/apk/SUPERVILLAINED-godot-debug.apk
#   apk-greenzone  preset "Android Green Zone" (debug) -> build/apk/SUPERVILLAINED-godot-greenzone-debug.apk (phase 06)
#   release        preset "Android Release"           -> build/apk/SUPERVILLAINED-godot-release.apk (the preset comes in phase 17)
# The Green Zone presets carry the feature `greenzone` and the filters scripts/godot/edition_filter.py writes (checked
# fresh first: a stale filter would ship the wrong files).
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
export_preset() {  # mode, preset, output (absolute)
  local mode="$1" preset="$2" out="$3" log
  preset_exists "$preset" || { echo "export: no preset \"$preset\" in godot/export_presets.cfg"; exit 1; }
  mkdir -p "$(dirname "$out")"; rm -f "$out"
  log="$PWD/build/export-$(basename "$out").log"
  python3 -I scripts/godot/sync_art.py | tail -1
  if ! timeout 900 godot --headless --path godot "--export-$mode" "$preset" "$out" >"$log" 2>&1 || [ ! -s "$out" ]; then
    tail -30 "$log"; echo "export: \"$preset\" failed (log: ${log#"$PWD"/})"; exit 1
  fi
  grep -E "^(ERROR|WARNING)" "$log" | grep -v "Could not set V-Sync" | head -10 || true
  echo "export: $preset -> ${out#"$PWD"/} ($(du -h "$out" | cut -f1))"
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

case "$TARGET" in
  web)
    export_preset release "Web" "$PWD/build/web/index.html"
    for f in index.html index.wasm index.pck index.js; do [ -s "build/web/$f" ] || { echo "export: no build/web/$f"; exit 1; }; done
    ;;
  web-debug)
    # The full game's web build as a debug export (phase 10): the DEBUG menu behind the title (F2), for the web smoke's
    # band case (npm run godot:websmoke -- --band); never published.
    export_preset debug "Web" "$PWD/build/web-debug/index.html"
    for f in index.html index.wasm index.pck index.js; do [ -s "build/web-debug/$f" ] || { echo "export: no build/web-debug/$f"; exit 1; }; done
    ;;
  web-greenzone)
    edition_fresh
    export_preset release "Web Green Zone" "$PWD/build/web-greenzone/index.html"
    for f in index.html index.wasm index.pck index.js; do
      [ -s "build/web-greenzone/$f" ] || { echo "export: no build/web-greenzone/$f"; exit 1; }
    done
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
    preset_exists "Android Release" || { echo "export: the preset \"Android Release\" comes in phase 17"; exit 1; }
    export_preset release "Android Release" "$PWD/build/apk/SUPERVILLAINED-godot-release.apk"
    check_apk "$PWD/build/apk/SUPERVILLAINED-godot-release.apk"
    ;;
  *) echo "usage: scripts/godot/export.sh web|web-debug|web-greenzone|apk|apk-greenzone|release"; exit 2 ;;
esac
