# Laporan Quality Engineering & Release Candidate (Phase 4)
**Proyek:** SMART KJA (Smart Keramba Jaring Apung — Kampung Madong, Tanjungpinang)  
**Versi:** `1.0.0-rc.1+2`  
**Tanggal:** 10 Desember 2026  

---

## 1. Automated Testing & Defect Resolution (30%)

### Cakupan Pengujian Otomatis
1. **`test/widget_test.dart` (Model & Formatter Dasar)**
   - Parsing `WaterStatusExtension.fromString` (`AMAN`, `WASPADA`, `BAHAYA`, nilai null).
   - Parsing payload RTDB pada `SensorData.fromMap`, format desimal koma Indonesia, serta deteksi RTC tidak terkalibrasi (tahun `2000`).
2. **`test/unit/viewmodels_test.dart` (Unit & ViewModel Tests)**
   - `SensorData.isFresh` (data < 20 menit vs > 20 menit) dan invarian ambang batas `AppConstants`.
   - `DashboardViewModel`: pemuatan cache awal, pengisian sparkline historis, penghitungan delta tren nyata (`formatTrendDelta`), pemicu `hazardTriggerCount` saat status `BAHAYA` masuk melalui stream, dan fallback offline saat stream gagal.
   - `HistoryViewModel`: filter rentang tanggal, reset filter, dan ekspor format CSV.
   - `ChartViewModel`: perpindahan periode (`24 Jam` / `7 Hari`), pergantian parameter (`suhu`, `doVal`, `turbidity`), serta statistik Min/Avg/Max.
   - `SettingsViewModel`: persistensi `ThemeMode`, sakelar alarm suara, dan penyimpanan timestamp pemberian pakan (`recordFeeding`) via `SharedPreferences`.
3. **`test/widget/dashboard_widget_test.dart` (Widget & Integration UI Tests)**
   - `StatusBannerCard` (status `AMAN`, `WASPADA`, `BAHAYA` & interaksi tap).
   - `SensorCard` (tampilan angka desimal Indonesia & penanganan sparkline < 2 titik).
   - `DashboardScreen` terhubung ke `FakeSensorRepository`: verifikasi label `Node KJA-01 • Kampung Madong`, kartu sensor, aksi tombol `Semua Data`, dan pencatatan pakan `Catat`.
   - `ProfileScreen` (tab **Perangkat**): verifikasi tampilan status alat & lokasi tunggal tanpa elemen akun/logout.
   - `HistoryScreen`: verifikasi daftar entri riwayat dan dialog `Ekspor Data CSV`.

### Defect Kritis yang Diselesaikan
| ID | Temuan / Defect | Akar Masalah | Perbaikan |
| :--- | :--- | :--- | :--- |
| **DEF-01** | Body **Beranda** dan AppBar **Riwayat** tampil putih kosong | `AppTheme` menetapkan `minimumSize: Size(double.infinity, 48)` yang konflik dengan `Row` tanpa batas lebar (`BoxConstraints forces an infinite width`) | Mengubah default `minimumSize` tema ke `Size(64, 48)` dan memberi ukuran eksplisit pada tombol di `Row` |
| **DEF-02** | Release APK berisiko gagal akses jaringan | `android/app/src/main/AndroidManifest.xml` belum mencantumkan `INTERNET` permission | Menambahkan `<uses-permission android:name="android.permission.INTERNET"/>` pada manifest utama |
| **DEF-03** | Format tanggal Indonesia fallback ke format angka mentah | `initializeDateFormatting('id_ID', null)` belum dipanggil saat startup | Menambahkan inisialisasi locale di `lib/main.dart` |
| **DEF-04** | Header status `ONLINE` tetap menyala meski data berumur lama | Belum membedakan koneksi stream vs kesegaran timestamp (`isFresh`) | Memisahkan status `LIVE` (< 20 mnt), `DATA LAMA / STANDBY` (> 20 mnt), dan `OFFLINE` |
| **DEF-05** | Assertion `ListTile background color or ink splashes may be invisible` terdeteksi oleh widget test di `ProfileScreen` | `ListTile`/`SwitchListTile` dibungkus `Container` berwarna tanpa ancestor `Material` | Membungkus daftar pengaturan dengan widget `Material` dan menyelaraskan footer ke `v1.0.0-rc.1 (Build 2)` |

---

## 2. Code Quality & Refactoring (20%)
- **Konsolidasi Konstanta Lokasi:** Memusatkan identitas alat & lokasi tunggal (`deviceName`, `deviceLocation`, `deviceLocationShort`, `deviceCoverage`) di `lib/core/constants/app_constants.dart` agar konsisten di seluruh layar.
- **Pemangkasan Coupling Auth yang Tidak Dipakai:** Menghapus dependensi `AuthViewModel` / `AuthRepository` dari `main.dart`, `splash_screen.dart`, dan `profile_screen.dart` sesuai alur pemantauan tunggal tanpa akun pengguna.
- **Static Analyzer:** Mengaktifkan aturan `package:flutter_lints/flutter.yaml` dan merapikan konstruktor `const` agar `flutter analyze` bersih (0 issue).

---

## 3. Performance & Accessibility (15%)

### Tindakan Perbaikan Nyata
1. **Isolasi Repaint Grafik (`RepaintBoundary`):**
   - Membungkus `LineChart` pada `SensorCard` (`lib/views/dashboard/widgets/sensor_card.dart`), `StatusBannerCard`, dan `ChartScreen` (`lib/views/chart/chart_screen.dart`) dengan `RepaintBoundary` agar pembaruan stream sensor tidak memicu *repaint* seluruh `ListView`.
2. **Optimasi Startup:**
   - Menghapus inisialisasi stream `FirebaseAuth.authStateChanges()` yang tidak lagi dibutuhkan dari `MultiProvider` di `main.dart`.
   - Memuat data cache lokal terlebih dahulu di `DashboardViewModel` sebelum request jaringan selesai (*instant first-paint*).
3. **Aksesibilitas (*TalkBack / Screen Reader & Font Scaling*):**
   - Menambahkan widget `Semantics` deskriptif pada `StatusBannerCard`, `SensorCard`, dan `LineChart` di `ChartScreen` sehingga pembaca layar membaca parameter, angka, satuan, status, dan ambang batas dalam satu kalimat utuh.
   - Menambahkan `tooltip` pada tombol ikon AppBar dan menggunakan `Flexible` + `TextOverflow.ellipsis` pada kartu nilai di `SensorCard` & header Beranda untuk mencegah *overflow* saat skala teks sistem diperbesar.

---

## 4. Security Review (MASVS-lite) (15%)

| Domain MASVS-lite | Pemeriksaan | Status & Tindakan |
| :--- | :--- | :--- |
| **MASVS-STORAGE** | Penyimpanan data lokal & backup perangkat | `android:allowBackup="false"` diterapkan di `AndroidManifest.xml` agar `SharedPreferences` tidak dapat diekstrak via ADB backup. Tidak ada password/token admin disimpan di aplikasi mobile. |
| **MASVS-NETWORK** | Keamanan komunikasi jaringan | `android:usesCleartextTraffic="false"` diterapkan di `AndroidManifest.xml`; seluruh koneksi Firebase RTDB menggunakan HTTPS/TLS (`https://smart-kja-nabil-default-rtdb.asia-southeast1.firebasedatabase.app`). |
| **MASVS-CODE / SIGNING** | Integritas artefak rilis | Release APK & AAB ditandatangani menggunakan release keystore (`android/key.properties` + `*.jks`) yang dikecualikan dari Git (`.gitignore`), tidak memakai kunci debug. |
| **MASVS-AUTH / BACKEND** | Kontrol akses Firebase RTDB | **Temuan:** Rules RTDB `.write: true` digunakan sementara agar Web Simulator tanpa backend server dapat mengirim data dummy saat demo lokal. **Mitigasi Produksi:** Terapkan rules tervalidasi di bawah ini setelah demo selesai. |

### Rekomendasi Hardening Firebase RTDB Rules (Pasca-Demo)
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

## 5. Release Build & Evidence (20%)
- **Versioning:** `1.0.0-rc.1+2` (`versionName: 1.0.0-rc.1`, `versionCode: 2`) pada `pubspec.yaml`.
- **Script Build & Verifikasi:** `bash /home/mizuuu/develop/smart_kja/build_phase4_rc1.sh`
  - Mengekstrak referensi mata kuliah ke `docs/referensi_mk/`.
  - Menjalankan `flutter analyze` & `flutter test` dan menyimpan log ke `docs/evidence/`.
  - Membuat release keystore lokal (`smart_kja_release.jks`) bila belum ada, mem-build `app-release.apk` & `app-release.aab`, memverifikasi signature APK ke `docs/evidence/apk_signature.txt`, serta meng-install RC1 ke perangkat Android yang terhubung.
  - **Catatan Toolchain Build:** Pada host build saat ini, folder NDK `28.2.13676358` tidak memiliki biner `llvm-strip`, sehingga `build.gradle.kts` dikonfigurasi dengan `keepDebugSymbols.add("**/*.so")` dan `ndk.debugSymbolLevel = "NONE"`. Artefak `app-release.apk` dan `app-release.aab` tetap ditandatangani penuh dengan release keystore (`smart_kja_release.jks`), dan dapat di-strip kembali ukurannya bila NDK lengkap dipasang untuk distribusi Play Store.
