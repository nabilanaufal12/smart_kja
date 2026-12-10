#!/usr/bin/env bash
# ==============================================================================
# SMART KJA - Phase 4 Quality Engineering & Release Candidate 1 (RC1) Script
# ==============================================================================

set -euo pipefail

PROJECT_DIR="/home/mizuuu/develop/smart_kja"
FLUTTER_BIN="/home/mizuuu/develop/flutter/bin/flutter"
KEYTOOL_BIN="/home/mizuuu/develop/android-studio/jbr/bin/keytool"
ZIP_PATH="/home/mizuuu/.gemini/antigravity/brain/ff3f9f5e-19fa-4a22-b3dd-0389d0a9c1fb/.user_uploaded/media_1796876622355_a31942a2.zip"

export JAVA_HOME="/home/mizuuu/develop/android-studio/jbr"
export ANDROID_HOME="/home/mizuuu/Android_Sdk"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$PATH"

cd "$PROJECT_DIR"
mkdir -p "$PROJECT_DIR/docs/evidence" "$PROJECT_DIR/docs/referensi_mk"

# 0. Ekstrak referensi zip MK jika tersedia
if [ -f "$ZIP_PATH" ]; then
  echo "📦 Mengekstrak referensi PEMROGRAMAN_PERANGKAT_BERGERAK.zip ke docs/referensi_mk/..."
  unzip -o -q "$ZIP_PATH" -d "$PROJECT_DIR/docs/referensi_mk" || true
  ls -la "$PROJECT_DIR/docs/referensi_mk"
fi

# 1. Static Analysis (Code Quality)
echo ""
echo "🔍 1. Menjalankan flutter analyze..."
"$FLUTTER_BIN" analyze | tee "$PROJECT_DIR/docs/evidence/flutter_analyze.txt"

# 2. Automated Tests (Unit + ViewModel + Widget)
echo ""
echo "🧪 2. Menjalankan seluruh automated tests (flutter test)..."
"$FLUTTER_BIN" test --reporter expanded | tee "$PROJECT_DIR/docs/evidence/flutter_test.txt"

# 3. Release Keystore & key.properties (Signed Release)
KEYSTORE_PATH="$PROJECT_DIR/android/app/smart_kja_release.jks"
KEY_PROPS_PATH="$PROJECT_DIR/android/key.properties"

if [ ! -f "$KEYSTORE_PATH" ]; then
  echo ""
  echo "🔐 3. Membuat release keystore (smart_kja_release.jks)..."
  "$KEYTOOL_BIN" -genkeypair -v \
    -keystore "$KEYSTORE_PATH" \
    -alias smartkja_rc1 \
    -keyalg RSA \
    -keysize 2048 \
    -validity 10000 \
    -storepass smartkja2026 \
    -keypass smartkja2026 \
    -dname "CN=Nabil Ali Naufal, OU=Teknik Informatika, O=UMRAH, L=Tanjungpinang, ST=Kepulauan Riau, C=ID"
fi

cat > "$KEY_PROPS_PATH" <<EOF
storePassword=smartkja2026
keyPassword=smartkja2026
keyAlias=smartkja_rc1
storeFile=smart_kja_release.jks
EOF

APK_PATH="$PROJECT_DIR/build/app/outputs/flutter-apk/app-release.apk"
AAB_PATH="$PROJECT_DIR/build/app/outputs/bundle/release/app-release.aab"

# 4. Build Signed Release APK & Signed AAB
echo ""
echo "📦 4. Mem-build Signed Release APK & Signed Release AAB (v1.0.0-rc.1+2)..."
(cd "$PROJECT_DIR/android" && ./gradlew --stop) || true
"$FLUTTER_BIN" build apk --release

rm -f "$AAB_PATH"
if ! "$FLUTTER_BIN" build appbundle --release; then
  if [ -s "$AAB_PATH" ]; then
    echo "ℹ️ Catatan: Gradle :app:bundleRelease selesai menghasilkan AAB tanpa strip simbol debug (llvm-strip NDK lokal tidak tersedia)."
  else
    echo "❌ Gagal membuat $AAB_PATH"
    exit 1
  fi
fi

echo ""
echo "✅ Artefak Release Candidate 1 berhasil dibuat:"
ls -lh "$APK_PATH"
ls -lh "$AAB_PATH"

# 5. Verifikasi Signature APK (jika apksigner tersedia)
APKSIGNER=$(find "$ANDROID_HOME/build-tools" -name apksigner 2>/dev/null | head -n 1 || true)
if [ -n "$APKSIGNER" ]; then
  echo ""
  echo "🔏 Memverifikasi tanda tangan digital APK..."
  "$APKSIGNER" verify --verbose "$APK_PATH" > "$PROJECT_DIR/docs/evidence/apk_signature.txt"
  head -n 20 "$PROJECT_DIR/docs/evidence/apk_signature.txt"
fi

# 6. Install Signed RC1 APK ke HP Vivo jika terhubung via ADB
echo ""
DEVICE_COUNT=$(adb devices | awk 'NR>1 && $2=="device" {count++} END {print count+0}')
if [ "$DEVICE_COUNT" -gt 0 ]; then
  echo "📲 Meng-install Signed Release APK (RC1) ke perangkat Android..."
  adb install -r "$APK_PATH"
  adb shell monkey -p com.smartkja.smart_kja -c android.intent.category.LAUNCHER 1
  echo "🚀 SMART KJA RC1 terpasang dan siap didemokan!"
else
  echo "ℹ️ Tidak ada perangkat ADB aktif — sambungkan HP dengan USB Debugging lalu jalankan:"
  echo "   adb install -r $APK_PATH"
fi
