#!/usr/bin/env bash
# Godot toolchain for the SUPERVILLAINED port on an Ubuntu 22.04/24.04 cloud container (root); docs/godot-port/SETUP.md.
# Godot + export templates, Xvfb/GL/lavapipe, JDK 17, Android SDK (cmdline-tools, platform-tools, android-36,
# build-tools 36.1.0), editor settings, a fallback debug keystore. Idempotent, non-interactive, no secrets; <= 100 lines
# of <= 200 bytes (it is also the cloud environment's setup script). Usage: bash setup.sh [path/to/godot/project]
set -euo pipefail
GODOT_VER="${GODOT_VER:-4.8}"                    # pinned; 4.8-stable verified 2026-12-15
TAG="${GODOT_VER}-stable"; TPL_VER="${GODOT_VER}.stable"
BASE="https://github.com/godotengine/godot-builds/releases/download/$TAG"
GDIR=/opt/godot; DL="${SV_DL:-/tmp/godot-setup-dl}"
TPL="$HOME/.local/share/godot/export_templates/$TPL_VER"
ES="$HOME/.config/godot/editor_settings-$GODOT_VER.tres"
KS="$HOME/.local/share/godot/keystores/debug.keystore"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
[ -n "$SDK" ] || { [ -d /root/android-sdk ] && SDK=/root/android-sdk || SDK=/opt/android-sdk; }
JDK=/usr/lib/jvm/java-17-openjdk-amd64           # Godot 4.8's Android build targets Java 17
CLT=commandlinetools-linux-17093898_latest.zip; CLT_SHA1=004febf4fc1c08a429c3a8bb9811ce5b48c69652
SDK_PKGS=("platform-tools" "platforms;android-36" "build-tools;36.1.0")   # android_source config.gradle
log() { printf '[setup] %s\n' "$*"; }
SOFT=1; [ -f scripts/godot/setup.sh ] && SOFT=0   # in the repository: fail loudly; as the environment's script: never block
trap '[ "$SOFT" = 1 ] && { log "failed: the session runs npm run godot:setup"; exit 0; }' ERR
fetch() { [ -s "$DL/$1" ] || { log "download $1"; curl -fsSL --retry 3 -o "$DL/$1.part" "$2" && mv "$DL/$1.part" "$DL/$1"; }; }
mkdir -p "$DL"

# 1. System packages: fetch/unzip, Xvfb + Mesa GL (llvmpipe) + lavapipe (Vulkan), X11 libs, JDK 17, ffmpeg (phase 03:
#    godot/tools/bake_sounds.gd decodes the bark for the band's bucket with it).
PKGS=(curl unzip ca-certificates xvfb xauth libgl1 libgl1-mesa-dri libglx-mesa0 libegl1 mesa-vulkan-drivers
  libx11-6 libxcursor1 libxinerama1 libxrandr2 libxi6 libxext6 libxrender1 libxkbcommon0 libfontconfig1
  openjdk-17-jdk-headless ffmpeg)
miss=(); for p in "${PKGS[@]}"; do dpkg -s "$p" >/dev/null 2>&1 || miss+=("$p"); done
if [ ${#miss[@]} -gt 0 ]; then
  log "apt install ${miss[*]}"; apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends "${miss[@]}" >/dev/null
else log "apt packages: all present"; fi

# 1b. Pillow (phase 03: scripts/godot/sync_art.py decodes the title's animated WebP into frames with it).
if python3 -c 'import PIL' 2>/dev/null; then log "pillow: present"
else
  log "pip install Pillow"
  python3 -m pip install --quiet Pillow 2>/dev/null || python3 -m pip install --quiet --break-system-packages Pillow
fi

# 2. Godot editor (standard, not .NET) at /opt/godot/godot, on PATH as /usr/local/bin/godot.
GV=$("$GDIR/godot" --headless --version 2>/dev/null || true)
if [[ "$GV" == "$TPL_VER".* ]]; then
  log "godot $TPL_VER: present"
else
  fetch "SHA512-SUMS-$TAG.txt" "$BASE/SHA512-SUMS.txt"; Z="Godot_v${TAG}_linux.x86_64.zip"; fetch "$Z" "$BASE/$Z"
  (cd "$DL" && grep " $Z\$" "SHA512-SUMS-$TAG.txt" | sha512sum -c --quiet -)
  mkdir -p "$GDIR"; unzip -q -o "$DL/$Z" -d "$GDIR"; rm -f "$DL/$Z"
  ln -sfn "$GDIR/Godot_v${TAG}_linux.x86_64" "$GDIR/godot"; log "godot installed: $("$GDIR/godot" --headless --version)"
fi
ln -sfn "$GDIR/godot" /usr/local/bin/godot

# 3. Export templates: only what the port ships (web no-threads, Android, Linux x86_64 for tests).
if [ "$(cat "$TPL/version.txt" 2>/dev/null)" = "$TPL_VER" ] && [ -f "$TPL/android_source.zip" ] \
   && [ -f "$TPL/web_nothreads_release.zip" ]; then
  log "export templates $TPL_VER: present"
else
  fetch "SHA512-SUMS-$TAG.txt" "$BASE/SHA512-SUMS.txt"; T="Godot_v${TAG}_export_templates.tpz"; fetch "$T" "$BASE/$T"
  (cd "$DL" && grep " $T\$" "SHA512-SUMS-$TAG.txt" | sha512sum -c --quiet -)
  X="$DL/tpl-x"; rm -rf "${X:?}"; mkdir -p "$X" "$(dirname "$TPL")"
  unzip -q -o "$DL/$T" 'templates/version.txt' 'templates/icudt_godot.dat' 'templates/web_*' \
    'templates/android_*' 'templates/linux_*.x86_64' -d "$X"
  rm -rf "${TPL:?}"; mv "$X/templates" "$TPL"; rmdir "$X"; rm -f "$DL/$T"; log "templates installed: $(du -sh "$TPL" | cut -f1)"
fi

# 4. Android SDK: command-line tools, then the packages Godot checks for (licenses accepted).
SM="$SDK/cmdline-tools/latest/bin/sdkmanager"
if [ ! -x "$SM" ]; then
  fetch "$CLT" "https://dl.google.com/android/repository/$CLT"
  echo "$CLT_SHA1  $DL/$CLT" | sha1sum -c --quiet -
  rm -rf "${SDK:?}/cmdline-tools/latest" "${DL:?}/clt-x"; mkdir -p "$SDK/cmdline-tools" "$DL/clt-x"
  unzip -q "$DL/$CLT" -d "$DL/clt-x"; mv "$DL/clt-x/cmdline-tools" "$SDK/cmdline-tools/latest"; rmdir "$DL/clt-x"
  rm -f "$DL/$CLT"
fi
want=(); for p in "${SDK_PKGS[@]}"; do [ -f "$SDK/${p//;//}/source.properties" ] || want+=("$p"); done
if [ ${#want[@]} -gt 0 ]; then
  log "sdkmanager ${want[*]}"; export JAVA_HOME="$JDK"
  "$SM" --sdk_root="$SDK" --licenses < <(yes) >/dev/null 2>&1
  "$SM" --sdk_root="$SDK" "${want[@]}" < <(yes) >/dev/null 2>&1
else log "android sdk packages: all present in $SDK"; fi
for p in "${SDK_PKGS[@]}"; do [ -f "$SDK/${p//;//}/source.properties" ] || { log "MISSING $p"; false; }; done

# 5. A fallback debug keystore for the editor settings (alias androiddebugkey, password android; not a secret).
#    The port's APKs are signed with the committed godot/keystores/port-debug.keystore instead: export.sh sets
#    GODOT_ANDROID_KEYSTORE_DEBUG_* and _RELEASE_*, so every container signs with the same key (README, D10).
if [ ! -s "$KS" ]; then
  mkdir -p "$(dirname "$KS")"; "$JDK/bin/keytool" -genkeypair -keystore "$KS" -alias androiddebugkey \
    -storepass android -keypass android -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1; log "fallback debug keystore created"
else log "fallback debug keystore: $KS"; fi

# 6. Editor settings for headless exports: SDK, JDK, fallback keystore (set or replaced; export.sh reads the SDK back).
mkdir -p "$(dirname "$ES")"
[ -s "$ES" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$ES"
set_es() { local k="$1" v="$2"; if grep -q "^$k = " "$ES"; then sed -i "s|^$k = .*|$k = \"$v\"|" "$ES"
  else printf '%s = "%s"\n' "$k" "$v" >> "$ES"; fi; }
set_es export/android/android_sdk_path "$SDK"; set_es export/android/java_sdk_path "$JDK"
set_es export/android/debug_keystore "$KS"; set_es export/android/debug_keystore_user androiddebugkey
set_es export/android/debug_keystore_pass android; log "editor settings: $ES"

# 7. Optional: import a project once (fills .godot/: class_name cache, imported textures).
if [ -n "${1:-}" ] && [ -f "$1/project.godot" ]; then
  log "import $1"; timeout 900 godot --headless --path "$1" --import >/dev/null 2>&1 || log "import exited $?"
fi
log "ready: $(godot --headless --version) | templates $(ls "$TPL" | wc -l) files | sdk $SDK | jdk $JDK"
