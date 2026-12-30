#!/bin/bash
set -euo pipefail
umask 077
export LC_ALL=en_US.UTF-8
root="${RUNNER_TEMP:?}/ci190"
keychain="$root/ci-sign.keychain-db"
profile="$root/distribution.mobileprovision"
p12="$root/distribution.p12"
installed=''
kcpass="$(openssl rand -hex 32)"
trap 'if [[ -n "$installed" ]]; then rm -f -- "$installed"; fi; security delete-keychain "$keychain" >/dev/null 2>&1 || true; rm -f -- "$p12" "$profile" "$root/profile.plist"' EXIT
printf '%s' "${SV_PROFILE:?}" | base64 -D > "$profile"
printf '%s' "${SV_P12:?}" | base64 -D > "$p12"
unset SV_PROFILE SV_P12
security cms -D -i "$profile" -o "$root/profile.plist"
profid="$(/usr/libexec/PlistBuddy -c 'Print :UUID' "$root/profile.plist")"
[[ "$profid" =~ ^[0-9A-Fa-f-]{36}$ ]]
pdir="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$pdir"
test ! -e "$pdir/$profid.mobileprovision"
installed="$pdir/$profid.mobileprovision"
cp "$profile" "$installed"
orig=()
while IFS= read -r item; do [[ -z "$item" ]] || orig+=("$item"); done < <(security list-keychains -d user | sed -E 's/^[[:space:]]*"(.*)"[[:space:]]*$/\1/')
security create-keychain -p "$kcpass" "$keychain"
security set-keychain-settings -lut 3600 "$keychain"
security unlock-keychain -p "$kcpass" "$keychain"
security list-keychains -d user -s "$keychain" "${orig[@]}"
security import "$p12" -P "${SV_CERT_PASSWORD:?}" -t cert -f pkcs12 -k "$keychain" -T /usr/bin/codesign -T /usr/bin/security >/dev/null
unset SV_CERT_PASSWORD
rm -f -- "$p12"
security set-key-partition-list -S apple-tool:,apple: -k "$kcpass" "$keychain" >/dev/null
unset kcpass
echo "Signing identity installed in a temporary keychain"
python3 -I -u ci/archive.py --stage "$root/stage" --out "$root/products" --godot "$root/Godot.app/Contents/MacOS/Godot" --profile "$profile"
test -s "$root/products/verification.json"
echo "Verified archive and export"
python3 -I - "$root/products/verification.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
print("Verified IPA SHA-256:",d["sha256"])
PY
