# LAPORAN PHASE 4 — QUALITY ENGINEERING & RELEASE CANDIDATE 1 (RC1)
## Aplikasi Pemantauan Kualitas Air Keramba Jaring Apung (**SMART KJA**)

**Mata Kuliah:** Pemrograman Perangkat Bergerak (PPB)  
**Institusi:** Program Studi Teknik Informatika — Universitas Maritim Raja Ali Haji (UMRAH)  
**Lokasi Pemantauan:** Node KJA-01 • Kampung Madong, Tanjungpinang, Kepulauan Riau  
**Versi Release Candidate:** `1.0.0-rc.1+2` (`versionName: 1.0.0-rc.1`, `versionCode: 2`)  
**Tanggal Pengujian & Verifikasi:** 10 Desember 2026  

### Anggota Kelompok 2
| No | Nama Lengkap | NIM | Fokus Peran Phase 4 |
| :---: | :--- | :---: | :--- |
| 1 | **Yehezkiel Alman Siambaton** | `2401020110` | Security Review MASVS-lite (15%) |
| 2 | **Nabil** | `2401020073` | Live Demo, Integrasi Real-Time, & Release Build RC1 (20%) |
| 3 | **Balqis Manisa** | `2401020069` | Automated Testing & Defect Resolution (30%) |
| 4 | **Annisa Darmawan** | `2401020087` | Code Quality & Refactoring (20%) |
| 5 | **Rauf Hidayat** | `2401020057` | Performance & Accessibility (15%) |

---

## BAB I — PENDAHULUAN & RINGKASAN EKSEKUTIF

Phase 4 berfokus pada **Quality Engineering & Release Candidate (RC1)** untuk memastikan aplikasi **SMART KJA** siap dipasang (*release-signed*), stabil secara fungsional, bersih dari isu static analysis, teruji performanya, memenuhi daftar periksa keamanan dasar (MASVS-lite), serta memiliki dokumentasi rilis lengkap.

Berdasarkan **D.5 Rubrik Phase 4 (Bobot MK 20%)**, seluruh lima indikator utama telah dieksekusi dan didokumentasikan sebagai berikut:

| Indikator Rubrik D.5 | Bobot | Hasil Aktual | Status |
| :--- | :---: | :--- | :---: |
| **Automated Testing & Defect Resolution** | 30% | 17/17 unit, ViewModel, & widget/screen test lulus (`All tests passed!`); 5 defect kritis (`DEF-01` s.d. `DEF-05`) diselesaikan | **Memenuhi Level 4** |
| **Code Quality & Refactoring** | 20% | Arsitektur MVVM konsisten, coupling Auth tidak terpakai dihapus, konstanta dikonsolidasikan di `AppConstants`, `flutter analyze` bersih (`No issues found!`) | **Memenuhi Level 4** |
| **Performance & Accessibility** | 15% | Isolasi `RepaintBoundary` pada grafik, cache-first startup, `Semantics` untuk TalkBack, `tooltip`, guard font-scaling (`Flexible`/`ellipsis`), & profiling Firefox Profiler (`3.4s`) | **Memenuhi Level 4** |
| **Security Review (MASVS-lite)** | 15% | `allowBackup="false"`, `usesCleartextTraffic="false"`, keystore rilis dikecualikan di `.gitignore`, verifikasi `apksigner` (`v2 scheme: true`), & rancangan hardening Firebase RTDB Rules | **Memenuhi Level 4** |
| **Release Build & Documentation** | 20% | Signed `app-release.apk` (`488M`) & `app-release.aab` (`133M`), versi `1.0.0-rc.1+2`, `RELEASE_NOTES.md`, terpasang di perangkat Android uji, & Web/Simulator aktif di Firebase Hosting | **Memenuhi Level 4** |

---

## BAB II — AUTOMATED TESTING & DEFECT RESOLUTION (BOBOT 30%)

### 2.1 Strategi & Cakupan Automated Testing
Pengujian otomatis dibangun menggunakan `flutter_test` dengan pola *Dependency Injection* melalui kontrak `SensorRepository` (`FakeSensorRepository`) serta `SharedPreferences.setMockInitialValues({})` agar seluruh logika bisnis dan UI dapat diuji deterministik tanpa bergantung pada koneksi internet atau hardware IoT fisik.

Total terdapat **17 automated test cases** dalam 3 berkas uji:

| No | Berkas Uji | Kategori | Skenario Pengujian | Hasil |
| :---: | :--- | :--- | :--- | :---: |
| 1 | `test/widget_test.dart` | Model & Enum | `WaterStatus parsing from string matches firmware expectations` | **PASS** |
| 2 | `test/widget_test.dart` | Model & Payload | `SensorData.fromMap correctly parses values and device telemetry from Firebase RTDB format` | **PASS** |
| 3 | `test/widget_test.dart` | Formatter | `DateFormatter handles Indonesian decimal comma formatting` | **PASS** |
| 4 | `test/widget_test.dart` | Formatter & RTC | `DateFormatter gracefully detects uncalibrated RTC (Year 2000)` | **PASS** |
| 5 | `test/unit/viewmodels_test.dart` | Invariant Model | `isFresh returns true for recent data and false for stale data` | **PASS** |
| 6 | `test/unit/viewmodels_test.dart` | Ambang Batas | `AppConstants thresholds maintain logical ordering` | **PASS** |
| 7 | `test/unit/viewmodels_test.dart` | Formatter | `DateFormatter.formatFreshness formats relative ages properly` | **PASS** |
| 8 | `test/unit/viewmodels_test.dart` | ViewModel | `DashboardViewModel loads cached snapshot, seeds sparklines, and reacts to BAHAYA stream event` | **PASS** |
| 9 | `test/unit/viewmodels_test.dart` | ViewModel | `DashboardViewModel sets offline mode when stream emits error` | **PASS** |
| 10 | `test/unit/viewmodels_test.dart` | ViewModel | `HistoryViewModel filters by date range and exports CSV` | **PASS** |
| 11 | `test/unit/viewmodels_test.dart` | ViewModel | `ChartViewModel computes min, avg, max and switches parameter` | **PASS** |
| 12 | `test/unit/viewmodels_test.dart` | Persistence | `SettingsViewModel persists theme mode, alarm toggle, and last feeding time` | **PASS** |
| 13 | `test/widget/dashboard_widget_test.dart` | Widget Core | `StatusBannerCard renders AMAN, WASPADA, BAHAYA states` | **PASS** |
| 14 | `test/widget/dashboard_widget_test.dart` | Widget Core | `SensorCard renders metric and handles single-point sparkline` | **PASS** |
| 15 | `test/widget/dashboard_widget_test.dart` | Integrasi Screen | `DashboardScreen renders Kampung Madong, sensor cards, and records feeding` | **PASS** |
| 16 | `test/widget/dashboard_widget_test.dart` | Integrasi Screen | `ProfileScreen shows live device telemetry and location without user account or logout` | **PASS** |
| 17 | `test/widget/dashboard_widget_test.dart` | Integrasi Screen | `HistoryScreen displays telemetry rows and CSV export dialog` | **PASS** |

*Bukti Log:* `docs/evidence/flutter_test.txt` (`00:02 +17: All tests passed!`) dan gambar `01_flutter_test_lengkap.png` / `02_flutter_test_terminal_1.png` / `03_flutter_test_terminal_2.png`.

### 2.2 Defect Resolution (Penyelesaian Bug Kritis)
Selama pengujian UI, widget test, dan build rilis, ditemukan 5 defect kritis yang seluruhnya telah ditangani:

| ID | Temuan / Defect | Akar Masalah | Perbaikan yang Dilakukan |
| :---: | :--- | :--- | :--- |
| **DEF-01** | Body **Beranda** dan AppBar **Riwayat** tampil putih kosong | `AppTheme` menetapkan `minimumSize: Size(double.infinity, 48)` yang konflik dengan `Row` tanpa batas lebar (`BoxConstraints forces an infinite width`) | Mengubah default `minimumSize` tema di `lib/core/theme/app_theme.dart` menjadi `Size(64, 48)` dan memberi ukuran eksplisit pada tombol di `Row`. |
| **DEF-02** | Release APK berisiko gagal mengakses Firebase | `android/app/src/main/AndroidManifest.xml` belum mencantumkan izin `INTERNET` | Menambahkan `<uses-permission android:name="android.permission.INTERNET"/>` pada manifest utama. |
| **DEF-03** | Format tanggal Indonesia error saat startup | `initializeDateFormatting('id_ID', null)` belum dipanggil saat inisialisasi | Menambahkan pemanggilan `initializeDateFormatting('id_ID', null)` sebelum `runApp()` di `lib/main.dart`. |
| **DEF-04** | Header `ONLINE` tetap aktif meski data kedaluwarsa | Belum membedakan koneksi stream vs umur timestamp (`isFresh`) serta scope variabel `isLive` | Memisahkan indikator status menjadi **`LIVE`** (≤ 20 menit), **`DATA LAMA / STANDBY`** (> 20 menit), dan **`OFFLINE`** (mode cache lokal). |
| **DEF-05** | Assertion `ListTile background color or ink splashes may be invisible` tertangkap oleh widget test pada `ProfileScreen` | `ListTile`/`SwitchListTile` dibungkus `Container` berwarna tanpa ancestor `Material` | Membungkus daftar menu di `ProfileScreen` dengan widget `Material(clipBehavior: Clip.antiAlias)` dan menyelaraskan versi footer ke `v1.0.0-rc.1 (Build 2)`. |

---

## BAB III — CODE QUALITY & REFACTORING (BOBOT 20%)

1. **Penerapan Arsitektur MVVM (Model–View–ViewModel):**
   Kode pada direktori `lib/` dipisahkan menjadi `core/` (`config`, `constants`, `theme`, `utils`), `data/` (`models`, `repositories`, `services`), `viewmodels/`, dan `views/`. Pemisahan ini memudahkan pengujian unit & widget secara terisolasi.
2. **Penghapusan Coupling Autentikasi yang Tidak Terpakai:**
   Sesuai cakupan pemantauan tunggal pada 1 lokasi (**Node KJA-01 • Kampung Madong**), dependensi `AuthViewModel` dan `AuthRepository` dihapus dari `MultiProvider` di `lib/main.dart`, layar `SplashScreen` diarahkan langsung ke `MainNavigationScreen`, dan tab ke-4 (`ProfileScreen`) direfaktor menjadi halaman **Status Alat & Lokasi**.
3. **Sentralisasi Konstanta & Telemetri Perangkat:**
   Identitas lokasi tunggal serta fallback metadata perangkat (`defaultLoraFreq`, `defaultRssi`, `defaultMacAddress`, `defaultBatteryPercent`, `defaultBatteryVoltage`, `defaultFirmwareVersion`) dipusatkan pada `lib/core/constants/app_constants.dart`.
4. **Static Code Analysis:**
   Konfigurasi `package:flutter_lints/flutter.yaml` aktif pada `analysis_options.yaml`, dan eksekusi `flutter analyze` menghasilkan **`No issues found! (ran in 6.5s)`** (lihat `docs/evidence/flutter_analyze.txt` dan `04_flutter_analyze_lengkap.png`).

---

## BAB IV — PERFORMANCE & ACCESSIBILITY (BOBOT 15%)

### 4.1 Tindakan Optimasi Performa & Hasil Profiling
- **Isolasi Repaint Grafik (`RepaintBoundary`):** Seluruh komponen grafik `LineChart` pada `SensorCard` (`lib/views/dashboard/widgets/sensor_card.dart`), `StatusBannerCard`, dan `ChartScreen` (`lib/views/chart/chart_screen.dart`) dibungkus dengan `RepaintBoundary` agar pembaruan stream sensor tidak memicu *repaint* pada keseluruhan `ListView`.
- **Optimasi Startup & Cache-First:** Menghapus stream autentikasi dari `main.dart` serta memuat snapshot terakhir dari `LocalStorageService` di `DashboardViewModel` sebelum request Firebase selesai (*instant first-paint*).
- **Profiling Nyata (Firefox Profiler — `08_performance_firefox_profiler.png`):**
  Pengujian performa terhadap deployment `https://smart-kja-nabil.web.app` selama rentang **3,4 detik** (`PID: 1705`) menunjukkan penggunaan memori yang stabil dan eksekusi *main thread* yang sangat ringan (`promise callback` hanya `1.0ms` / 1 sample), tanpa hambatan *long-task* yang mengganggu responsivitas antarmuka.

### 4.2 Aksesibilitas (*Accessibility*)
- **Screen Reader (`Semantics` & `tooltip`):** Menambahkan widget `Semantics` deskriptif pada `StatusBannerCard`, `SensorCard`, dan `ChartScreen` agar pembaca layar (*TalkBack*) menyampaikan parameter, nilai, satuan, dan status air secara utuh, serta `tooltip` pada tombol ikon AppBar.
- **Font Scaling Guard & Kontras Lapangan:** Menerapkan `Flexible` dan `TextOverflow.ellipsis` pada kartu nilai di `SensorCard` dan header Beranda untuk mencegah *render overflow* ketika ukuran teks perangkat diperbesar, serta menyediakan mode **Tema Terang (Lapang)** dan **Tema Gelap (Malam)** pada tab Perangkat.
- *(Catatan verifikasi HP fisik: screenshot tampilan font besar & tema gelap pada perangkat Android fisik menunggu kiriman dari rekan pemegang HP uji, Balqis.)*

---

## BAB V — SECURITY REVIEW MASVS-LITE (BOBOT 15%)

| Domain MASVS-lite | Area Pemeriksaan | Status & Temuan / Mitigasi |
| :--- | :--- | :--- |
| **MASVS-STORAGE** | Penyimpanan Data Lokal & Backup | `android:allowBackup="false"` diterapkan di `AndroidManifest.xml` sehingga data `SharedPreferences` tidak dapat diekstrak melalui ADB backup. Aplikasi mobile tidak menyimpan token admin atau kredensial pengguna. |
| **MASVS-NETWORK** | Keamanan Transport Jaringan | `android:usesCleartextTraffic="false"` aktif pada `AndroidManifest.xml`. Seluruh komunikasi Firebase RTDB terenkripsi HTTPS/TLS (`https://smart-kja-nabil-default-rtdb.asia-southeast1.firebasedatabase.app`). |
| **MASVS-CODE / SIGNING** | Integritas Build & Proteksi Kunci | Release APK & AAB ditandatangani keystore produksi (`smart_kja_release.jks`, RSA 2048-bit, alias `smartkja_rc1`) dan diverifikasi oleh `apksigner verify --verbose` (`Verifies`, `APK Signature Scheme v2: true`, `Number of signers: 1`). File `android/key.properties`, `*.jks`, dan `*.keystore` dikecualikan dari Git melalui `.gitignore`. |
| **MASVS-AUTH / BACKEND** | Kontrol Akses Firebase RTDB | **Temuan Demo:** Rules RTDB saat ini masih terbuka (`.read: true`, `.write: true`) sementara agar Web Simulator tanpa server backend dapat mengirim data dummy selama demo offline. **Mitigasi Produksi:** Terapkan rules terautentikasi (`auth != null`) dan skema `.validate` di bawah ini setelah demo selesai. |

**Rancangan Hardening Firebase RTDB Rules (Pasca-Demo):**
```json
{
  "rules": {
    "monitoring": {
      ".read": true,
      ".write": "auth != null",
      ".validate": "newData.hasChildren(['suhu', 'do', 'turbidity', 'jarak', 'status', 'waktu']) && newData.child('suhu').isNumber() && newData.child('do').isNumber() && newData.child('turbidity').isNumber()"
    },
    "history": {
      ".read": true,
      ".write": "auth != null"
    }
  }
}
```

---

## BAB VI — RELEASE BUILD & DEPLOYMENT RC1 (BOBOT 20%)

| Tahapan / Artefak | Detail Hasil Verifikasi |
| :--- | :--- |
| **Versioning (`pubspec.yaml`)** | `1.0.0-rc.1+2` (`versionName: 1.0.0-rc.1`, `versionCode: 2`). |
| **Signed Release APK** | `build/app/outputs/flutter-apk/app-release.apk` (`488M` / `511.3MB`), terverifikasi valid oleh `apksigner` (`v2 scheme: true`). |
| **Signed Release AAB** | `build/app/outputs/bundle/release/app-release.aab` (`133M`), selesai dibangun Gradle `:app:bundleRelease`. |
| **Catatan Toolchain NDK** | Folder NDK `28.2.13676358` pada host build tidak memiliki biner `llvm-strip`, sehingga `android/app/build.gradle.kts` dikonfigurasi dengan `keepDebugSymbols.add("**/*.so")` dan `ndk.debugSymbolLevel = "NONE"`. Artefak tetap tersign penuh dengan release keystore; ukuran APK dapat dikompresi ulang (~30–45 MB) jika dibangun memakai NDK lengkap sebelum unggah ke Play Store. |
| **Instalasi Perangkat Uji** | Terpasang pada perangkat Android uji (Vivo): setelah `adb uninstall com.smartkja.smart_kja` (menghapus build debug lama yang memicu `INSTALL_FAILED_UPDATE_INCOMPATIBLE`), `adb install app-release.apk` berhasil (`Success`) dan aplikasi langsung terbuka (`Events injected: 1`). |
| **Deployment Web & Simulator** | 39 file berhasil di-deploy ke Firebase Hosting: Dashboard Web (`https://smart-kja-nabil.web.app`) dan Web Simulator (`https://smart-kja-nabil.web.app/simulator`, mencakup kontrol slider RSSI & Baterai real-time). |

---

## LAMPIRAN — JAWABAN SINGKAT PERTANYAAN TEKNIS PENYUSUNAN LAPORAN

1. **Apakah aturan Firebase sekarang sudah dikunci atau masih terbuka?**  
   Masih terbuka sementara (`.read: true`, `.write: true`) untuk kebutuhan demo Web Simulator tanpa server backend. Skema hardening (`auth != null` + `.validate`) sudah disiapkan dan didokumentasikan pada Bab V / `PHASE4_QA_REPORT.md`.
2. **Apakah kata sandi Firebase dan WiFi di `receiver.ino` sudah diganti dan dipindah ke `secrets.h`?**  
   Berkas firmware `receiver.ino` berada terpisah dari repositori mobile Flutter `smart_kja` (tidak ada file `.ino` di repo ini). Di sisi mobile & simulator, proyek sudah bermigrasi ke Firebase baru `smart-kja-nabil`, sementara `android/key.properties` dan `*.jks` dipisahkan dari Git melalui `.gitignore`.
3. **Apakah tag `v1.0.0-rc1` sudah di-push ke GitHub?**  
   Perubahan kode Phase 4 (`1.0.0-rc.1+2`) baru selesai diverifikasi di workspace lokal dan **belum di-commit/push** ke GitHub beserta tag-nya (`git tag v1.0.0-rc1` dapat dibuat saat commit/push akhir dilakukan).
4. **Apakah firmware gateway sudah kirim RSSI, baterai, dan tegangan ke Firebase, atau baru simulator?**  
   Saat ini **baru Web Simulator** (`simulator/index.html`) yang mengirim field `rssi`, `battery`, `voltage`, `loraFreq`, `mac`, `firmware`, dan `lokasi` secara real-time. Aplikasi Flutter (`SensorData.fromMap`) sudah mendukung pembacaan real-time semua field tersebut dan memiliki nilai fallback default bila firmware gateway hanya mengirim 6 field air.
5. **Alarm bahaya di aplikasi berupa suara/getar saja atau ada notifikasi sistem Android?**  
   Pada `lib/views/dashboard/dashboard_screen.dart` (`_checkAndTriggerHazardAlert`), saat kondisi `BAHAYA` masuk dan sakelar peringatan aktif, aplikasi memicu **getar (`HapticFeedback.heavyImpact()`), suara alert sistem (`SystemSound.play(SystemSoundType.alert)`), dan banner peringatan in-app (`SnackBar`)** — belum menggunakan push notification / background local notification tray.
6. **Berapa jumlah commit Phase 4 dan siapa saja yang commit?**  
   Seluruh pengerjaan Phase 4 pada 10 Desember 2026 masih berada di working tree lokal (belum di-commit/push terpisah di atas commit awal akun `nabilanaufal12`), dan seluruh hasil serta buktinya dikumpulkan di paket ZIP ini.
