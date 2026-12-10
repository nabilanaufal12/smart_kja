#!/usr/bin/env bash
# ==============================================================================
# SMART KJA - Deploy Web App & Simulator ke Firebase Hosting (Gratis)
# Project: smart-kja-nabil
# URL Utama (Dashboard & iPhone 7 PWA): https://smart-kja-nabil.web.app
# URL Simulator Data Dummy:              https://smart-kja-nabil.web.app/simulator
# ==============================================================================

set -e

PROJECT_DIR="/home/mizuuu/develop/smart_kja"
FLUTTER_BIN="/home/mizuuu/develop/flutter/bin/flutter"
PROJECT_ID="smart-kja-nabil"

cd "$PROJECT_DIR"

echo "🌊 1. Membangun aplikasi SMART KJA versi Web (Release)..."
"$FLUTTER_BIN" build web --release

echo "🎛️ 2. Menyertakan halaman Simulator IoT ke /simulator..."
mkdir -p "$PROJECT_DIR/build/web/simulator"
cp "$PROJECT_DIR/simulator/index.html" "$PROJECT_DIR/build/web/simulator/index.html"

echo "🔐 3. Memeriksa sesi login Firebase CLI..."
if ! npx -y firebase-tools@latest projects:list --non-interactive >/dev/null 2>&1; then
    echo "👉 Silakan login ke akun Google Firebase Anda di browser yang terbuka..."
    npx -y firebase-tools@latest login
fi

echo "🚀 4. Mengunggah ke Firebase Hosting ($PROJECT_ID)..."
npx -y firebase-tools@latest deploy --only hosting --project "$PROJECT_ID" --non-interactive

echo ""
echo "✅ DEPLOY BERHASIL!"
echo "📱 Aplikasi Web SMART KJA (buka di iPhone 7 / Browser):"
echo "   👉 https://$PROJECT_ID.web.app"
echo "🎛️ Website Simulator Data Dummy:"
echo "   👉 https://$PROJECT_ID.web.app/simulator"
