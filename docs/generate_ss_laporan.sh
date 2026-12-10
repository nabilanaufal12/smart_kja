#!/usr/bin/env bash
set -euo pipefail

EV_DIR="/home/mizuuu/develop/smart_kja/docs/evidence"
BROWSER_BIN=""
for candidate in google-chrome google-chrome-stable chromium chromium-browser brave-browser microsoft-edge; do
  if command -v "$candidate" >/dev/null 2>&1; then
    BROWSER_BIN="$(command -v "$candidate")"
    break
  fi
done

if [ -z "$BROWSER_BIN" ]; then
  echo "❌ Browser headless (google-chrome/chromium) tidak ditemukan di PATH."
  exit 1
fi

echo "📸 Mengambil 4 screenshot lengkap bukti testing & verifikasi Phase 4..."

"$BROWSER_BIN" --headless --disable-gpu --no-sandbox --hide-scrollbars \
  --window-size=1280,900 \
  --screenshot="$EV_DIR/ss_1_flutter_analyze.png" \
  "file://$EV_DIR/ss_1_flutter_analyze.html" 2>/dev/null

"$BROWSER_BIN" --headless --disable-gpu --no-sandbox --hide-scrollbars \
  --window-size=1320,820 \
  --screenshot="$EV_DIR/ss_2_flutter_test_lengkap.png" \
  "file://$EV_DIR/ss_2_flutter_test_lengkap.html" 2>/dev/null

"$BROWSER_BIN" --headless --disable-gpu --no-sandbox --hide-scrollbars \
  --window-size=1300,820 \
  --screenshot="$EV_DIR/ss_3_build_sign_adb.png" \
  "file://$EV_DIR/ss_3_build_sign_adb.html" 2>/dev/null

"$BROWSER_BIN" --headless --disable-gpu --no-sandbox --hide-scrollbars \
  --window-size=1300,860 \
  --screenshot="$EV_DIR/ss_4_deploy_dan_dokumen.png" \
  "file://$EV_DIR/ss_4_deploy_dan_dokumen.html" 2>/dev/null

"$BROWSER_BIN" --headless --disable-gpu --no-sandbox --hide-scrollbars \
  --window-size=1320,620 \
  --screenshot="$EV_DIR/ss_5_aapt_dan_certs.png" \
  "file://$EV_DIR/ss_5_aapt_dan_certs.html" 2>/dev/null

echo "✅ 5 Screenshot PNG lengkap siap dipakai di laporan:"
ls -lh \
  "$EV_DIR/ss_1_flutter_analyze.png" \
  "$EV_DIR/ss_2_flutter_test_lengkap.png" \
  "$EV_DIR/ss_3_build_sign_adb.png" \
  "$EV_DIR/ss_4_deploy_dan_dokumen.png" \
  "$EV_DIR/ss_5_aapt_dan_certs.png"

if [ "${NO_OPEN:-0}" != "1" ] && command -v xdg-open >/dev/null 2>&1; then
  xdg-open "$EV_DIR/ss_1_flutter_analyze.png" >/dev/null 2>&1 &
  xdg-open "$EV_DIR/ss_2_flutter_test_lengkap.png" >/dev/null 2>&1 &
  xdg-open "$EV_DIR/ss_3_build_sign_adb.png" >/dev/null 2>&1 &
  xdg-open "$EV_DIR/ss_4_deploy_dan_dokumen.png" >/dev/null 2>&1 &
  xdg-open "$EV_DIR/ss_5_aapt_dan_certs.png" >/dev/null 2>&1 &
fi
