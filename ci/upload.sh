#!/bin/bash
set -euo pipefail
umask 077
work="${RUNNER_TEMP:?}/ci190"
keys="$work/auth"
mkdir "$keys"
trap 'rm -rf -- "${keys:?}"; rm -f -- "$work/transport.log"' EXIT
[[ "${ASC_KID:?}" =~ ^[A-Z0-9]{10}$ ]]
[[ "${ASC_ISS:?}" =~ ^[a-fA-F0-9-]{36}$ ]]
printf '%s' "${ASC_P8:?}" | base64 -D > "$keys/AuthKey_${ASC_KID}.p8"
unset ASC_P8
export API_PRIVATE_KEYS_DIR="$keys"
files=("$work/products/export/"*.ipa)
test "${#files[@]}" -eq 1
ipa="${files[0]}"
test -s "$ipa"
python3 -I - "$work/products/verification.json" "$ipa" <<'PY'
import json,sys,hashlib
d=json.load(open(sys.argv[1]))
with open(sys.argv[2],"rb") as f:
    assert d['sha256']==hashlib.file_digest(f,'sha256').hexdigest()
assert str(d['build'])=='190' and d['version']=='2.1.7' and d['bundleID']=='com.zampano.supervillained' and d['teamID']=='83UMFQ8X74'
PY
echo 'Submitting verified release archive to App Store Connect for TestFlight processing'
if ! xcrun altool --upload-package "$ipa" -t ios --apple-id 6854187170 --bundle-id com.zampano.supervillained --bundle-short-version-string 2.1.7 --bundle-version 190 --apiKey "$ASC_KID" --apiIssuer "$ASC_ISS" --sync > "$work/transport.log" 2>&1; then
  python3 -I - "$work/transport.log" <<'PY'
import sys,re
s=open(sys.argv[1],errors='replace').read()
print("Apple transport returned a failure. Check delivery before retrying.")
for value in sorted(set(re.findall(r'(?:ITMS-[0-9]{4,6}|(?:ERROR|Error) [0-9]{3,6}|HTTP [0-9]{3})',s))): print(value)
for term in ('Invalid Bundle','authentication failed','already been uploaded','previously used','Invalid Signature','Invalid Provisioning Profile','invalid icon','duplicate','Missing required icon','not authorized','not found','validation failed','Missing Info.plist','Missing required keys','Invalid SDK','CFBundleVersion','NSCameraUsageDescription','NSMicrophoneUsageDescription','NSPhotoLibraryUsageDescription','asset validation failed','privacy manifest','minimum OS version'):
    if term.lower() in s.lower(): print(term)
PY
  exit 1
fi
echo 'App Store Connect upload command completed successfully. Verify processing in TestFlight.'
