#!/usr/bin/env bash
# Release build from project root, no private key stored in Git.
set -euo pipefail
: "${ANDROID_SDK_ROOT:?Android SDK required}"
: "${WAGORA_KEYSTORE:?Path to existing WAGORA-release.p12 required}"
: "${WAGORA_STORE_PASS_FILE:?Private password file required}"
GODOT="${GODOT:-godot}"
BT="$ANDROID_SDK_ROOT/build-tools/36.1.0"
mkdir -p build
"$GODOT" --headless --path . --editor --import
"$GODOT" --headless --path . --export-release Android "$(pwd)/build/WAGORA-unsigned.apk"
TEMPLATE="${GODOT_ANDROID_TEMPLATE:-$HOME/.local/share/godot/export_templates/4.8.stable/android_release.apk}"
python3 tools/fix_android_manifest.py build/WAGORA-unsigned.apk build/WAGORA-fixed.apk "$TEMPLATE"
"$BT/zipalign" -P 16 -f 4 build/WAGORA-fixed.apk build/WAGORA-aligned.apk
"$BT/apksigner" sign --ks "$WAGORA_KEYSTORE" --ks-key-alias wagora-release --ks-pass "file:$WAGORA_STORE_PASS_FILE" --out build/WAGORA-arm64.apk build/WAGORA-aligned.apk
"$BT/apksigner" verify --verbose --print-certs build/WAGORA-arm64.apk | tee build/signature-verification.txt
grep -qi '0b861b4f30c6ef92b9a4da7c8dc245ec9cc05152f6a481377a3ad0e8b96c4a67' build/signature-verification.txt
"$BT/aapt2" dump badging build/WAGORA-arm64.apk > build/apk-badging.txt
grep -q "package: name='com.sync30.wagora'" build/apk-badging.txt
grep -q "native-code: 'arm64-v8a'" build/apk-badging.txt
sha256sum build/WAGORA-arm64.apk > build/WAGORA-arm64.apk.sha256
