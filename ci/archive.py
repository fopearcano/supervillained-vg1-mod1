#!/usr/bin/env python3
"""Build and check the isolated SUPERVILLAINED 190 App Store IPA. Never upload."""
import argparse
import datetime as dt
import hashlib
import json
import os
from pathlib import Path
import platform
import plistlib
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import uuid
import xml.etree.ElementTree as ET
import zipfile

TEAM = "83UMFQ8X74"
BID = "com.zampano.supervillained"
APP = "SUPERVILLAINED"
TITLE = "SUPERVILLAINED: CRUSADER"
VERSION = "2.1.7"
BUILD = 190
SOURCE_SHA = "badf342435263565b09062e7bc10589b4157af3a79a87354e6c580efee234f3c"
UNUSED = "art-baked/audio/medieval.wav"
STEP = "startup"


def progress(label):
    global STEP
    STEP = label
    print(label, flush=True)


def check(ok, message):
    if not ok:
        raise SystemExit("Archive check failed: " + message)


def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def run(args, *, cwd=None, binary=False, godot_log=False):
    # Never relay subprocess output, arguments, temporary paths, or raw exceptions.
    r = subprocess.run(args, cwd=cwd, stdin=subprocess.DEVNULL, capture_output=True, timeout=1800)
    if r.returncode or godot_log:
        log = re.sub(rb"\x1b\[[\d;]*m", b"", r.stdout + b"\n" + r.stderr).lower()
        if r.returncode or re.search(rb"(?m)^\s*(script |parse )?error:", log):
            reason = "check the selected tool and runner setup"
            for pattern, hint in (
                (b"no space left", "free runner disk space"),
                (b"provisioning profile|requires a profile", "check installed profile name, certificate, team and entitlements"),
                (b"errsec|interaction is not allowed|code signing|codesign failed", "check keychain unlock, search list and codesign access"),
                (b"could not find.*scheme|no buildables|does not contain a scheme", "check target and shared scheme"),
                (b"undefined symbols|linker command failed|could not build module", "check the Godot device template and selected SDK"),
                (b"parse error|script error", "check Godot import and GDScript parsing"),
                (b"export template|template not found", "install the Godot 4.8 iOS template"),
                (b"asset catalog|appicon", "check the generated icon catalog"),
                (b"could not find|not found|no such file", "check runner tooling and generated inputs"),
            ):
                if re.search(pattern, log):
                    reason = hint
                    break
            raise SystemExit(f"{STEP} failed ({r.returncode}): {reason}.")
    return r.stdout if binary else r.stdout.decode("utf-8", "replace").strip()


def version(value):
    parts = re.match(r"^(\d+)(?:\.(\d+))?", value)
    check(parts, "unrecognized SDK or Xcode version")
    return int(parts[1]), int(parts[2] or 0)


def validate_stage(stage):
    src = stage / "source"
    manifest_path = stage / "provenance/source-sha256.json"
    check(digest(manifest_path) == SOURCE_SHA, "use the unmodified candidate-190 source manifest")
    manifest = json.loads(manifest_path.read_bytes())
    check(not src.is_symlink() and not any(p.is_symlink() for p in src.rglob("*")), "unexpected source link")
    check({p.relative_to(src).as_posix(): digest(p) for p in src.rglob("*") if p.is_file()} == manifest,
          "candidate files differ from the approved snapshot")
    v = json.loads((src / "scripts/godot/version.json").read_bytes())
    check(v == {"code": BUILD, "name": VERSION}, "incorrect source version")
    check(not any(p.startswith("godot/art/music/") for p in manifest), "recorded music present")
    return src, manifest


def profile(path):
    data = plistlib.loads(run(["security", "cms", "-D", "-i", path], binary=True))
    e = data["Entitlements"]
    check(data["ExpirationDate"].replace(tzinfo=dt.timezone.utc) > dt.datetime.now(dt.timezone.utc),
          "provisioning profile expired")
    check(TEAM in data["TeamIdentifier"] and e.get("com.apple.developer.team-identifier") == TEAM
          and e["application-identifier"] in {p + "." + BID for p in data["ApplicationIdentifierPrefix"]},
          "profile team or explicit application identifier mismatch")
    check("iOS" in data["Platform"] and "ProvisionedDevices" not in data and not data.get("ProvisionsAllDevices")
          and e.get("get-task-allow") is False and e.get("beta-reports-active") is True,
          "use an iOS App Store distribution profile with beta support")
    check(str(uuid.UUID(data["UUID"])) == data["UUID"].lower() and data["Name"].strip()
          and not re.search(r"[\r\n]", data["Name"]), "invalid provisioning profile identifiers")
    return data


def signing_identity(p):
    allowed = {hashlib.sha1(c).hexdigest().upper() for c in p["DeveloperCertificates"]}
    identities = run(["security", "find-identity", "-v", "-p", "codesigning"])
    matches = re.findall(r'(?m)^\s*\d+\)\s+([A-Fa-f0-9]{40})\s+"Apple Distribution: .*?\((' +
                         TEAM + r')\)"\s*$', identities)
    valid = [fp.upper() for fp, _ in matches if fp.upper() in allowed]
    check(len(valid) == 1, "expected exactly one matching Apple Distribution identity in the isolated keychain")
    return valid[0]


def prepare_preset(work):
    cfg = work / "godot/export_presets.cfg"
    blocks = [b for b in re.split(r"(?m)(?=^\[preset\.\d+\]$)", cfg.read_text()) if 'name="iOS"' in b.splitlines()]
    check(len(blocks) == 1, "expected one iOS preset")
    preset = re.sub(r"(?m)^\[preset\.\d+", "[preset.0", blocks[0])
    required = {'platform="iOS"', 'custom_features=""', 'export_filter="all_resources"',
                'application/export_project_only=true', 'application/app_store_team_id="ABCDE12345"',
                f'application/bundle_identifier="{BID}"', f'application/version="{BUILD}"',
                f'application/short_version="{VERSION}"', 'architectures/arm64=true',
                'exclude_filter="tests/*, tools/*, branding/*"'}
    check(required.issubset(preset.splitlines()), "unexpected iOS full campaign preset")
    preset = preset.replace('application/app_store_team_id="ABCDE12345"', f'application/app_store_team_id="{TEAM}"')
    preset = preset.replace('exclude_filter="tests/*, tools/*, branding/*"',
                            f'exclude_filter="tests/*, tools/*, branding/*, {UNUSED}"')
    cfg.write_text(preset)


def inspect_pack(pack, manifest):
    # Godot 4.8 unencrypted, standalone GDPC v4. Offsets are relative to the file data base.
    raw = pack.read_bytes()
    magic, fmt, major, minor, _, flags, base, index = struct.unpack_from("<4sIIIIIQQ", raw)
    check((magic, fmt, major, minor, flags) == (b"GDPC", 4, 4, 8, 2) and 0 < base < index < len(raw),
          "unexpected Godot pack format")
    count, = struct.unpack_from("<I", raw, index)
    check(1000 < count < 3000, "unexpected campaign pack size")
    cursor = index + 4
    files = {}
    for _ in range(count):
        length, = struct.unpack_from("<I", raw, cursor)
        cursor += 4
        path = raw[cursor:cursor + length].rstrip(b"\0").decode()
        cursor += length
        offset, size, _, entry_flags = struct.unpack_from("<QQ16sI", raw, cursor)
        cursor += 36
        check(entry_flags == 0 and base + offset + size <= index and path not in files,
              "invalid campaign pack directory")
        files[path] = memoryview(raw)[base + offset:base + offset + size]
    config = bytes(files["project.binary"])
    check(b"greenzone" not in config.lower() and b"res://main.tscn" in config and b"SUPERVILLAINED" in config,
          "wrong game edition or startup scene")
    scripts = {s[6:] + "c" for s in manifest if s.startswith("godot/src/") and s.endswith(".gd")}
    maps = {s[6:]: h for s, h in manifest.items() if s.startswith("godot/data/maps/") and s.endswith(".json")}
    check(len(scripts) == 331 and {p for p in files if p.endswith(".gdc")} == scripts and
          all(f"src/content/campaign/chapters/ch{i}.gdc" in files for i in range(1, 9)), "campaign script set mismatch")
    check(len(maps) == 34 and all(hashlib.sha256(files[p]).hexdigest() == sha for p, sha in maps.items()),
          "campaign map content mismatch")
    check("LICENSES.txt" in files and not any(p.startswith(("art/music/", "tools/", "tests/", "keystores/"))
          or "medieval.wav" in p.lower() for p in files), "unexpected export content or missing licenses")
    expected = {s[6:] for s in manifest if s.endswith((".mp3", ".wav")) and s != "godot/" + UNUSED}
    actual = {p[:-7] for p in files if p.endswith((".mp3.import", ".wav.import"))}
    streams = [Path(p).name for p in files if p.endswith((".mp3str", ".sample"))]
    check(len(expected) == 39 and actual == expected and len(streams) == len(expected)
          and all(sum(s.startswith(Path(p).name + "-") for s in streams) == 1 for p in expected),
          "sound effect or rhythm cue set mismatch")
    return {"entries": count, "sha256": hashlib.sha256(raw).hexdigest(), "chapters": 8, "scripts": len(scripts),
            "mapsMatching": len(maps), "recordedMusic": 0, "medievalFallbackPresent": False,
            "effectsAndCues": len(streams), "standaloneGreenZone": False}


def read_plist(path):
    try:
        return plistlib.loads(path.read_bytes())
    except plistlib.InvalidFileException:
        return plistlib.loads(run(["plutil", "-convert", "xml1", "-o", "-", path], binary=True))


def check_privacy(path):
    p = read_plist(path)
    expected = {"FileTimestamp": {"DDA9.1", "C617.1"}, "SystemBootTime": {"35F9.1"},
                "DiskSpace": {"E174.1", "85F4.1"}}
    reasons = {e["NSPrivacyAccessedAPIType"].removeprefix("NSPrivacyAccessedAPICategory"):
               set(e["NSPrivacyAccessedAPITypeReasons"]) for e in p["NSPrivacyAccessedAPITypes"]}
    check(p.get("NSPrivacyTracking") is False and not p.get("NSPrivacyTrackingDomains")
          and not p.get("NSPrivacyCollectedDataTypes") and reasons == expected, "review Godot privacy manifest")


def prepare_project(x):
    project = x / f"{APP}.xcodeproj"
    pbx = (project / "project.pbxproj").read_text()
    for k, v in {"PRODUCT_BUNDLE_IDENTIFIER": BID, "DEVELOPMENT_TEAM": TEAM, "MARKETING_VERSION": VERSION,
                 "CURRENT_PROJECT_VERSION": str(BUILD)}.items():
        check(set(re.findall(r"\b" + k + r"\s*=\s*([^;]+);", pbx)) == {v}, "Xcode project identity mismatch")
    targets = re.findall(r"(?m)^\s*([A-F0-9]{24})\s*/\* SUPERVILLAINED \*/\s*=\s*\{\s*isa = PBXNativeTarget;", pbx)
    check(len(targets) == 1, "cannot identify the application target")
    scheme = project / "xcshareddata/xcschemes" / f"{APP}.xcscheme"
    tree = ET.parse(scheme)
    refs = tree.findall(".//BuildableReference")
    check(refs and tree.find("ArchiveAction").get("buildConfiguration") == "Release"
          and all(r.get("BlueprintName") == APP and r.get("BuildableName") == APP + ".app" for r in refs),
          "unexpected Xcode scheme")
    changed = any(r.get("BlueprintIdentifier") != targets[0] for r in refs)
    if changed:
        for ref in refs:
            ref.set("BlueprintIdentifier", targets[0])
        tree.write(scheme, encoding="utf-8", xml_declaration=True)
    check_privacy(x / "PrivacyInfo.xcprivacy")
    info_path = x / APP / f"{APP}-Info.plist"
    info = read_plist(info_path)
    check(info.get("ITSAppUsesNonExemptEncryption") is False and not read_plist(x / APP / f"{APP}.entitlements"),
          "unexpected app capabilities or encryption declaration")
    # This game does not request these permissions. Discard only empty template strings.
    for k in ("NSCameraUsageDescription", "NSMicrophoneUsageDescription", "NSPhotoLibraryUsageDescription"):
        check(not info.get(k), "unexpected sensitive permission usage")
        info.pop(k, None)
    info_path.write_bytes(plistlib.dumps(info))
    return project, changed


def verify_app(app, expected, cert, pack_hash):
    run(["codesign", "--verify", "--deep", "--strict", app])
    with tempfile.TemporaryDirectory() as tmp:
        run(["codesign", "-d", "--extract-certificates", app], cwd=tmp)
        check(hashlib.sha1((Path(tmp) / "codesign0").read_bytes()).hexdigest().upper() == cert,
              "the signed product uses a different signing identity")
    embedded = profile(app / "embedded.mobileprovision")
    check(embedded["UUID"] == expected["UUID"] and cert in
          {hashlib.sha1(c).hexdigest().upper() for c in embedded["DeveloperCertificates"]},
          "embedded provisioning profile mismatch")
    progress("Reading the code signature entitlements in XML")
    blob = run(["codesign", "--display", "--entitlements", "-", "--xml", app], binary=True)
    parsed = subprocess.run(["plutil", "-convert", "xml1", "-o", "-", "-"], input=blob, capture_output=True)
    check(parsed.returncode == 0, "could not decode the signed entitlements as a property list")
    signed = plistlib.loads(parsed.stdout)
    check(signed.get("application-identifier") == embedded["Entitlements"]["application-identifier"]
          and signed.get("com.apple.developer.team-identifier") == TEAM and signed.get("get-task-allow", False) is False
          and signed.get("beta-reports-active") is True, "signed entitlements mismatch or beta reports not active")
    progress("Checking embedded property lists and Mach-O metadata")
    for p in app.rglob("*.plist"):
        read_plist(p)
    check_privacy(app / "PrivacyInfo.xcprivacy")
    info = read_plist(app / "Info.plist")
    check(info["CFBundleIdentifier"] == BID and info["CFBundleShortVersionString"] == VERSION
          and info["CFBundleVersion"] == str(BUILD) and info["CFBundleDisplayName"] == TITLE
          and info["CFBundleExecutable"] == APP, "packaged identity or version mismatch")
    check(info.get("ITSAppUsesNonExemptEncryption") is False and not info.get("UIFileSharingEnabled")
          and not info.get("LSSupportsOpeningDocumentsInPlace"), "unexpected export compliance or sharing flag")
    sdk = info["DTSDKName"]
    check(info["DTPlatformName"] == "iphoneos" and re.fullmatch(r"iphoneos[0-9.]+", sdk)
          and version(sdk[8:]) >= (26, 5) and int(info["DTXcode"]) >= 2650, "incorrect compiled SDK or Xcode")
    run(["xcrun", "lipo", app / APP, "-verify_arch", "arm64"])
    macho = run(["xcrun", "vtool", "-arch", "arm64", "-show-build", app / APP])
    check(re.search(r"(?m)^\s*platform\s+IOS\s*$", macho) and
          any(version(n) == version(sdk[8:]) for n in re.findall(r"(?m)^\s*sdk\s+([\d.]+)\s*$", macho)),
          "Mach-O is not an arm64 iPhoneOS build using the declared SDK")
    check(digest(app / f"{APP}.pck") == pack_hash, "Godot pack changed during archive or export")
    return {"sdk": sdk, "xcode": str(info["DTXcode"]), "platform": "IOS", "arm64Verified": True,
            "signatureVerified": True, "profileMatches": True, "keychainTeamMatches": True,
            "entitlements": {"teamIdentifierMatches": True, "applicationIdentifierMatches": True,
                             "getTaskAllow": False, "betaReportsActive": True},
            "privacyManifestVerified": True, "tracking": False, "nonExemptEncryption": False,
            "orientations": info.get("UISupportedInterfaceOrientations", [])}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("stage", "out", "profile", "godot"):
        parser.add_argument("--" + name, type=Path, required=True)
    args = parser.parse_args()
    os.umask(0o077)
    check(platform.system() == "Darwin" and sys.version_info >= (3, 11), "requires macOS and Python 3.11+")
    stage, out, godot = (p.resolve() for p in (args.stage, args.out, args.godot))
    check(not out.exists() and not out.is_relative_to(stage), "choose a new output directory outside the stage")
    progress("Checking candidate 190, Xcode and distribution identity")
    source, manifest = validate_stage(stage)
    check(run([godot, "--headless", "--version"]).startswith("4.8.stable.official."), "use official Godot 4.8 stable")
    check(version(run(["xcodebuild", "-version"]).removeprefix("Xcode ")) >= (26, 5)
          and version(run(["xcrun", "--sdk", "iphoneos", "--show-sdk-version"])) >= (26, 5),
          "select Xcode 26.5 or later with iOS SDK 26.5 or later")
    p = profile(args.profile.resolve())
    cert = signing_identity(p)
    out.mkdir(parents=True)
    work = out / "work"
    shutil.copytree(source, work)
    prepare_preset(work)
    run([sys.executable, "-I", "scripts/godot/app_version.py", "--check"], cwd=work)
    x = out / "xcode"
    x.mkdir()
    progress("Importing isolated Godot release sources")
    cmd = [godot, "--headless", "--path", work / "godot"]
    run([*cmd, "--import"], cwd=work, godot_log=True)
    progress("Exporting iOS project and validating campaign assets")
    run([*cmd, "--export-release", "iOS", x / f"{APP}.ipa"], cwd=work, godot_log=True)
    pack = inspect_pack(x / f"{APP}.pck", manifest)
    project, repaired = prepare_project(x)
    progress("Archiving Release for generic iOS with manual distribution signing")
    archive = out / f"{APP}.xcarchive"
    run(["xcodebuild", "-project", project, "-scheme", APP, "-configuration", "Release", "-sdk", "iphoneos",
         "-destination", "generic/platform=iOS", "-archivePath", archive, "-derivedDataPath", out / "derived",
         f"DEVELOPMENT_TEAM={TEAM}", "CODE_SIGN_STYLE=Manual", f"CODE_SIGN_IDENTITY={cert}",
         f"PROVISIONING_PROFILE_SPECIFIER={p['Name']}", "archive"])
    progress("Verifying signed archive and privacy declarations")
    check(read_plist(archive / "Info.plist")["ApplicationProperties"]["CFBundleIdentifier"] == BID,
          "archive identifier mismatch")
    archived = verify_app(archive / "Products/Applications" / f"{APP}.app", p, cert, pack["sha256"])
    options = dict(method="app-store-connect", destination="export", signingStyle="manual", teamID=TEAM,
                   signingCertificate=cert, provisioningProfiles={BID: p["Name"]},
                   manageAppVersionAndBuildNumber=False, testFlightInternalTestingOnly=False)
    options_file = out / "ExportOptions.plist"
    options_file.write_bytes(plistlib.dumps(options))
    progress("Exporting App Store Connect IPA for external testing")
    export = out / "export"
    run(["xcodebuild", "-exportArchive", "-archivePath", archive, "-exportPath", export,
         "-exportOptionsPlist", options_file])
    progress("Verifying exported IPA, signed entitlements and arm64 device executable")
    ipas = list(export.glob("*.ipa"))
    check(len(ipas) == 1, "expected exactly one exported IPA")
    ipa = export / f"{APP}.ipa"
    if ipas[0] != ipa:
        ipas[0].rename(ipa)
    with zipfile.ZipFile(ipa) as z:
        check(z.testzip() is None, "corrupt IPA")
    with tempfile.TemporaryDirectory() as tmp:
        run(["ditto", "-x", "-k", ipa, tmp])
        apps = list((Path(tmp) / "Payload").glob("*.app"))
        check(len(apps) == 1 and apps[0].name == APP + ".app", "unexpected IPA payload")
        signed = verify_app(apps[0], p, cert, pack["sha256"])
    check(signed == archived, "archive and IPA validation results differ")
    report = {"file": ipa.name, "sha256": digest(ipa), "version": VERSION, "build": BUILD,
              "bundleID": BID, "teamID": TEAM, "sourceManifestSha256": SOURCE_SHA, "pack": pack,
              "schemeRepaired": repaired, "archiveVerified": True, "exportMethod": "app-store-connect",
              "internalOnly": False, "uploaded": False, **signed}
    (out / "verification.json").write_text(json.dumps(report, indent=2) + "\n")
    print("Validated build: " + json.dumps({k:report[k] for k in ("build","version","sdk","platform","xcode","signatureVerified","profileMatches","arm64Verified","internalOnly","pack")},separators=(",",":")),flush=True)
    print("Verified SUPERVILLAINED: CRUSADER 2.1.7 (190) for iOS. No upload.", flush=True)


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        raise SystemExit(f"{STEP} failed ({type(exc).__name__}). Check the runner prerequisites for this step.") from None
