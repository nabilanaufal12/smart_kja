#!/usr/bin/env bash
set -e

export JAVA_HOME=/home/mizuuu/develop/android-studio/jbr
export ANDROID_HOME=/home/mizuuu/Android_Sdk
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$PATH"

APK_PATH="/home/mizuuu/develop/smart_kja/build/app/outputs/apk/debug/app-debug.apk"

echo "📱 Memeriksa perangkat Android yang terhubung..."
adb devices

DEVICE_COUNT=$(adb devices | awk 'NR>1 && $2=="device" {count++} END {print count+0}')
if [ "$DEVICE_COUNT" -eq 0 ]; then
    echo "❌ HP belum terdeteksi oleh ADB (pastikan layar HP tidak terkunci & 'USB Debugging' di Opsi Developer aktif)."
    echo "💡 Cek di HP Vivo: Pengaturan -> Sistem -> Opsi developer -> aktifkan 'Debugging USB'."
    exit 1
fi

echo "🔨 Memastikan APK SMART KJA terbaru..."
cd /home/mizuuu/develop/smart_kja/android
./gradlew assembleDebug

echo "📲 Meng-install APK ke HP..."
adb install -r "$APK_PATH"

echo "🚀 Membuka aplikasi SMART KJA di HP..."
adb shell monkey -p com.smartkja.smart_kja -c android.intent.category.LAUNCHER 1

echo "✅ Selesai! Aplikasi di HP sudah terhubung ke smart-kja-nabil."
