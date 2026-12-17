# Panduan Pengujian Lapangan & Lanjutan — SMART KJA

**Lokasi Uji:** Node KJA-01 • Kampung Madong, Tanjungpinang, Kepulauan Riau  
**Versi Aplikasi Target:** `v1.0.0-rc.1+2`  
**Tujuan:** Menjembatani masa transisi dari pengujian Web Simulator menuju operasional perangkat IoT & lapangan secara penuh.

---

## 1. Pengujian Integrasi Hardware IoT & Firmware (`ESP32 + LoRa 433 MHz`)

Jalankan langkah berikut ketika unit sensor fisik dan gateway LoRa sudah aktif kembali:

1. **Verifikasi Kredensial Gateway (`receiver.ino` & `secrets.h`)**
   - Pastikan seluruh kredensial WiFi SSID/Password, URL Firebase RTDB, serta kredensial autentikasi dipisahkan ke `secrets.h` (tidak hardcoded di `receiver.ino` dan tidak di-commit ke Git).
   - Pastikan firmware gateway menyertakan autentikasi (`auth != null`) sesuai `database.rules.json` saat menulis ke `/monitoring` dan `/history`.
   - **Kriteria Lulus:** HTTP status `200 OK` di Serial Monitor saat push JSON, tanpa error `401 Permission denied`.

2. **Kalibrasi Sensor Fisik vs Alat Ukur Standar (Lab/Lapangan)**
   - **Suhu Air (`DS18B20`):** bandingkan pembacaan sensor terhadap termometer air rujukan (`toleransi <= ±0.5 °C`).
   - **Oksigen Terlarut (`DO`):** kalibrasi 100% saturasi / larutan nol oksigen dan bandingkan terhadap DO meter portable (`toleransi <= ±0.3 mg/L`).
   - **Kekeruhan (`Turbidity`):** verifikasi nilai dasar air jernih (`0–25 NTU`) dan air keruh standar.
   - **Sinkronisasi Waktu (`RTC / NTP`):** pastikan timestamp `"waktu"` berformat `YYYY-MM-DD HH:mm:ss` tahun berjalan (bukan fallback tahun `2000`, agar tidak ditandai `Waktu tidak valid` oleh `DateFormatter`).

3. **Verifikasi Sumber Data Asli vs Simulasi**
   - Firmware gateway asli tidak mengirim `"source": "simulator"`, sehingga lencana **`SIMULASI`** di AppBar Beranda dan keterangan **`Web Simulator IoT`** pada tab Perangkat otomatis hilang dan berubah menjadi mode **`GATEWAY`**.

---

## 2. Pengujian Ketahanan Lapangan, Sinyal LoRa, & Jaringan Buruk

1. **Uji Jarak & Redaman Sinyal LoRa (`433 MHz`)**
   - Uji kirim paket dari posisi Keramba ke Pos Pantau dengan memantau nilai `rssi` (dBm) dan `jarak` (m) di tab **Perangkat** (`Kuat >= -75 dBm`, `Sedang -75..-89 dBm`, `Lemah <= -90 dBm`).
2. **Uji Daya & Solar Cell**
   - Catat penurunan baterai selama 24 jam penuh siang-malam (`battery` % dan `voltage` V) dan pastikan alert baterai rendah `< 35%` terbaca akurat di tab Perangkat.
3. **Uji Transisi Kesegaran Data & Offline Cache**
   - **LIVE (< 20 menit):** data baru masuk memicu update UI real-time (< 2 detik).
   - **DATA LAMA / STANDBY (> 20 menit):** matikan pengirim selama 21 menit; pastikan chip header berpindah ke `STANDBY` dan banner peringatan data > 20 menit tampil.
   - **OFFLINE (Mode Pesawat / WiFi & Seluler mati):** tutup dan buka kembali aplikasi; pastikan snapshot terakhir tetap tampil dari cache lokal (`SharedPreferences`) dan chip berubah ke `OFFLINE`.

---

## 3. Pengujian Performa Skala Besar, Ekspor CSV, & Aksesibilitas HP Fisik

Lakukan pada perangkat Android fisik (mis. Vivo V2110) dengan APK split-per-ABI (`app-arm64-v8a-release.apk`):

1. **Uji Profil Performa (`flutter run --profile`)**
   - Isi `/history` dengan >= 500–1.000 entri historis (bisa memakai mode otomatis Web Simulator interval 2 detik).
   - Buka **Flutter DevTools → tab Performance**, scroll tab **Riwayat** dan ganti periode **24 Jam / 7 Hari** + parameter di tab **Grafik**.
   - **Kriteria Lulus:** Render frame stabil mendekati 60 fps (`< 16.6 ms/frame`) tanpa jank berkepanjangan atau memory leak.
2. **Uji Ekspor CSV di Perangkat Fisik**
   - Buka tab **Riwayat** → ketuk **Ekspor CSV**.
   - Uji tombol **`Salin CSV`** (tempel ke WhatsApp/Catatan untuk memastikan format kolom `Tanggal,Jam,Suhu,DO,Turbidity,Status` utuh).
   - Uji tombol **`Simpan .CSV`** → pastikan file `.csv` tersimpan tanpa crash dan dapat dibuka di spreadsheet/Excel dengan kolom rapi (UTF-8 BOM).
3. **Uji Aksesibilitas & Tema Gelap**
   - Aktifkan **Tema Gelap** di tab **Perangkat** → periksa seluruh 4 tab (**Beranda**, **Riwayat**, **Grafik**, **Perangkat**) memiliki kontras teks yang nyaman dibaca tanpa kartu putih menyilaukan.
   - Set **Ukuran Teks HP ke Maksimal** di Pengaturan Android → pastikan tidak ada overflow (`RenderFlex overflowed`) di Beranda maupun Perangkat.
   - Jalankan **Accessibility Scanner** dan **TalkBack** → sentuh `StatusBannerCard` dan `SensorCard`, pastikan pembacaan label suara sesuai dan deskriptif.

---

## 4. Checklist Keamanan Lanjutan Sebelum Operasional Publik

- [ ] Hapus/cabut **Database Secret** lama setelah seluruh gateway migrasi ke Firebase Authentication token terkelola.
- [ ] Pastikan `android/key.properties` dan `android/app/*.jks` dicadangkan di media offline terenkripsi di luar GitHub.
- [ ] Jika nanti dipasang NDK `llvm-strip` pada environment build (`Android Studio SDK Manager → SDK Tools → NDK`), aktifkan kembali strip simbol native agar ukuran split APK turun hingga ~20–30 MB.
