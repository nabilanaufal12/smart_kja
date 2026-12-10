# Release Notes — SMART KJA v1.0.0-rc.1 (Build 2)

**Tanggal Rilis:** 10 Desember 2026  
**Status:** Release Candidate 1 (RC1) — Siap Demo Phase 4  
**Lokasi Pemantauan:** Node KJA-01 • Kampung Madong, Tanjungpinang, Kepulauan Riau  

---

## Ringkasan Rilis
Rilis **v1.0.0-rc.1+2** menghadirkan aplikasi pemantauan kualitas air Keramba Jaring Apung (**SMART KJA**) dalam kondisi siap pasang (*production-signed APK & AAB*) untuk pemantauan tunggal di **Kampung Madong, Tanjungpinang**, terintegrasi secara *real-time* dengan Firebase Realtime Database (`smart-kja-nabil`) serta didukung Web Simulator IoT di Firebase Hosting (`https://smart-kja-nabil.web.app/simulator`).

---

## Fitur Utama pada RC1
1. **Akses Langsung Tanpa Login Akun Pengguna**
   - Menghapus hambatan login/profil pengguna sesuai cakupan alat tunggal 1 daerah (`Node KJA-01 • Kampung Madong`).
   - Tab ke-4 diperbarui menjadi **Perangkat** (*Status Alat & Lokasi*) yang menampilkan status koneksi live (`ONLINE`/`OFFLINE`), lokasi alat, jarak node ke pos pantau, serta spesifikasi node IoT (`ESP32-WROOM`, LoRa `433 MHz`, sensor `DS18B20`, `DO`, `Turbidity`).
2. **Dashboard Beranda Real-Time & Adaptif**
   - Indikator status header dinamis (`LIVE` < 20 menit, `STANDBY / DATA LAMA` > 20 menit, `OFFLINE` mode cache lokal).
   - Sparkline 6 titik terkini diambil dari `/history` Firebase lengkap dengan selisih tren nyata tiap sensor.
   - Klasifikasi 3 tingkat konsisten (`Optimal`, `Waspada`, `Bahaya`) pada Suhu Air, Oksigen Terlarut (DO), dan Kekeruhan (NTU).
   - Kartu rekomendasi pakan adaptif sesuai status air serta pencatatan waktu pakan tersimpan lokal (`SharedPreferences`).
   - Peringatan otomatis (*haptic vibration*, suara sistem, dan banner peringatan) saat status air berubah ke `BAHAYA`.
3. **Riwayat, Grafik Analisis, & Ekspor CSV**
   - Tab **Riwayat** dan **Grafik** otomatis tersinkronisasi saat dibuka; tersedia filter rentang tanggal, statistik Min/Rata-rata/Maks, dan ekspor format CSV.

---

## Perbaikan Bug Kritis (*Defect Resolution*)
- **Fix Layout Blank Putih di Beranda & AppBar Riwayat:** Menghapus `minimumSize: Size(double.infinity, 48)` dari tema global `ElevatedButton` dan `OutlinedButton` di `lib/core/theme/app_theme.dart` yang sebelumnya memicu `BoxConstraints forces an infinite width` saat tombol diletakkan di dalam `Row`.
- **Fix Izin Internet pada Release Build:** Menambahkan `<uses-permission android:name="android.permission.INTERNET"/>` secara eksplisit pada `android/app/src/main/AndroidManifest.xml` (sebelumnya hanya ada di manifest `debug`/`profile`).
- **Fix Format Tanggal Bahasa Indonesia:** Menginisialisasi `initializeDateFormatting('id_ID', null)` di `lib/main.dart` agar `DateFormatter` tidak melempar `LocaleDataException`.
- **Fix Scope Variabel `isLive` di `_buildBody`:** Memastikan seluruh kartu diagnostik di `DashboardScreen` membaca status kesegaran data secara akurat.

---

## Artefak & Cara Pasang
- **Signed Release APK:** `build/app/outputs/apk/release/app-release.apk`
- **Signed App Bundle (AAB):** `build/app/outputs/bundle/release/app-release.aab`
- **Instalasi ke Perangkat Android via ADB:**
  ```bash
  adb install -r build/app/outputs/apk/release/app-release.apk
  ```
