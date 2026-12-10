#!/usr/bin/env bash
# Jalankan web server lokal untuk SMART KJA Dummy Data Simulator
cd /home/mizuuu/develop/smart_kja/simulator
echo "🌐 SMART KJA Web Simulator berjalan di: http://localhost:8080"
echo "Tekan Ctrl+C untuk menghentikan server."
python3 -m http.server 8080
