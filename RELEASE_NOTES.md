# Release Notes — SMART KJA v1.0.0-rc.1 (Build 2)

**Tanggal Rilis:** 17 Desember 2026 (Pembaruan Keamanan & RC1)  
**Status:** Release Candidate 1 (RC1) — Terverifikasi & Rules Terkunci  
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
3. **Riwayat, Grafik Analisis, & Ekspor CSV Nyata**
   - Tab **Riwayat** dan **Grafik** otomatis tersinkronisasi saat dibuka; tersedia filter rentang tanggal, statistik Min/Rata-rata/Maks, dan ekspor CSV (**`Salin CSV`** ke clipboard & **`Simpan .CSV`** UTF-8 BOM).
   - Dukungan **Tema Gelap** adaptif pada Beranda, Riwayat, Grafik, dan Perangkat, serta lencana sumber **`SIMULASI`** saat data berasal dari Web Simulator IoT.

---

## Peningkatan Keamanan & Keandalan (17 Desember 2026)
- **Penguncian & Validasi Firebase RTDB (`database.rules.json`):** Menutup `.read`/`.write` di root, mewajibkan `.write: "auth != null"` pada `/monitoring` dan `/history/$recordId` (append-only), serta validasi tipe/rentang/enum `status` (`AMAN|WASPADA|BAHAYA`).
- **Penanganan Status Tidak Valid (`WaterStatus.unknown`):** Nilai status `null` atau tidak dikenali tidak lagi jatuh ke status hijau `AMAN`, melainkan tampil netral (`UNKNOWN`) dan menahan tombol catat pakan.
- **Hardening Release Signing:** Menghapus password keystore dari `build_phase4_rc1.sh`, merotasi keystore baru secara interaktif (`prompt_secret`), dan menghapus fallback `debug` signing di `android/app/build.gradle.kts`.

---

## Artefak & Cara Pasang
- **Signed Split APK (Direkomendasikan untuk Android ARM64):** `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (`167M`)
- **Signed Split APK Lainnya:** `app-armeabi-v7a-release.apk` (`155M`), `app-x86_64-release.apk` (`168M`)
- **Signed App Bundle (AAB):** `build/app/outputs/bundle/release/app-release.aab` (`132M`)
- **Instalasi ke Perangkat Android via ADB:**
  ```bash
  adb uninstall com.smartkja.smart_kja && adb install build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
  ```
