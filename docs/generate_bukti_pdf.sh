#!/usr/bin/env bash
set -euo pipefail

HTML_PATH="/home/mizuuu/develop/smart_kja/docs/BUKTI_PHASE4_SMART_KJA.html"
PDF_PATH="/home/mizuuu/develop/smart_kja/docs/BUKTI_PHASE4_SMART_KJA.pdf"

BROWSER_BIN=""
for candidate in google-chrome google-chrome-stable chromium chromium-browser brave-browser microsoft-edge; do
  if command -v "$candidate" >/dev/null 2>&1; then
    BROWSER_BIN="$(command -v "$candidate")"
    break
  fi
done

if [ -n "$BROWSER_BIN" ]; then
  echo "📄 Mengonversi HTML ke PDF menggunakan $BROWSER_BIN..."
  "$BROWSER_BIN" \
    --headless \
    --disable-gpu \
    --no-sandbox \
    --no-pdf-header-footer \
    --print-to-pdf="$PDF_PATH" \
    "file://$HTML_PATH" 2>/dev/null || \
  "$BROWSER_BIN" \
    --headless \
    --disable-gpu \
    --no-pdf-header-footer \
    --print-to-pdf="$PDF_PATH" \
    "file://$HTML_PATH"
elif command -v wkhtmltopdf >/dev/null 2>&1; then
  echo "📄 Mengonversi HTML ke PDF menggunakan wkhtmltopdf..."
  wkhtmltopdf --enable-local-file-access "$HTML_PATH" "$PDF_PATH"
elif command -v weasyprint >/dev/null 2>&1; then
  echo "📄 Mengonversi HTML ke PDF menggunakan weasyprint..."
  weasyprint "$HTML_PATH" "$PDF_PATH"
else
  echo "❌ Tidak ditemukan browser headless/wkhtmltopdf/weasyprint di PATH."
  echo "   Buka file berikut di browser lalu tekan Ctrl+P -> Save as PDF:"
  echo "   $HTML_PATH"
  exit 1
fi

if [ -s "$PDF_PATH" ]; then
  echo "✅ PDF bukti Phase 4 berhasil dibuat:"
  ls -lh "$PDF_PATH"
  if command -v xdg-open >/dev/null 2>&1; then
    xdg-open "$PDF_PATH" >/dev/null 2>&1 &
  fi
else
  echo "❌ Gagal menghasilkan $PDF_PATH"
  exit 1
fi
