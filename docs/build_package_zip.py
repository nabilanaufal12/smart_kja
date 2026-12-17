#!/usr/bin/env python3
"""Bundel lengkap berkas laporan, log, konfigurasi non-rahasia, kode test, dan screenshot Phase 4 ke 1 file .zip."""

import os
import subprocess
import zipfile

PROJECT_DIR = "/home/mizuuu/develop/smart_kja"
DOCS_DIR = os.path.join(PROJECT_DIR, "docs")
EV_DIR = os.path.join(DOCS_DIR, "evidence")
SCREENSHOTS_DIR = "/home/mizuuu/Pictures/Screenshots"
UPLOADED_DIR = "/home/mizuuu/.gemini/antigravity/brain/ff3f9f5e-19fa-4a22-b3dd-0389d0a9c1fb/.user_uploaded"
OUT_ZIP = os.path.join(DOCS_DIR, "PAKET_LENGKAP_PHASE4_SMART_KJA.zip")


def ensure_generated_artifacts() -> None:
    env = os.environ.copy()
    env["NO_OPEN"] = "1"
    subprocess.run(["bash", os.path.join(DOCS_DIR, "generate_ss_laporan.sh")], check=True, env=env)
    subprocess.run(["python3", os.path.join(DOCS_DIR, "generate_laporan_docx.py")], check=True, env=env)
    if not os.path.isfile(os.path.join(DOCS_DIR, "BUKTI_PHASE4_SMART_KJA.pdf")):
        subprocess.run(["bash", os.path.join(DOCS_DIR, "generate_bukti_pdf.sh")], check=True, env=env)
    if not os.path.isfile(os.path.join(DOCS_DIR, "SCRIPT_PRESENTASI_PHASE4.pdf")):
        subprocess.run(["bash", os.path.join(DOCS_DIR, "generate_script_pdf.sh")], check=True, env=env)


def build_readme_text() -> str:
    return """PAKET BERKAS LENGKAP PHASE 4 — SMART KJA (v1.0.0-rc.1+2)
Tanggal Pengumpulan Data Laptop: 10 Desember 2026
Lokasi Pemantauan: Node KJA-01 • Kampung Madong, Tanjungpinang, Kepulauan Riau

ISI FOLDER DI DALAM ZIP INI:
1. 01_NASKAH_DAN_DOKUMEN_LAPORAN/
   - ISI_LAPORAN_PHASE4_LENGKAP.md       -> Naskah laporan lengkap Bab I–VI + Lampiran Jawaban Poin 9 Icha (siap copy-paste ke Word/Docs).
   - LAPORAN_TESTING_PHASE4_SMART_KJA.docx -> Dokumen Word lengkap berisi tabel pengujian & 4 screenshot terminal tertanam.
   - BUKTI_PHASE4_SMART_KJA.pdf          -> Dokumen ringkasan bukti Phase 4 (6 halaman, siap cetak/lampiran).
   - SCRIPT_PRESENTASI_PHASE4.pdf        -> Script pembagian penjelasan Kelompok 2.
   - PHASE4_QA_REPORT.md & RELEASE_NOTES.md

2. 02_LOG_DAN_KONFIGURASI_RAW/
   - flutter_test.txt, flutter_analyze.txt, apk_signature.txt (file log utuh)
   - AndroidManifest.xml, .gitignore, pubspec.yaml, analysis_options.yaml
   (CATATAN KEAMANAN: File rahasia smart_kja_release.jks dan android/key.properties SENGAJA TIDAK DISERTAKAN.)

3. 03_SCREENSHOT_BUKTI_LAPTOP/
   - 01 s.d. 24: Seluruh screenshot terminal, struktur lib/, kode RepaintBoundary & Semantics,
     Firefox Profiler performa web, AndroidManifest & .gitignore, apksigner verify, Firebase Rules,
     build APK/AAB + ADB install Success, deploy Firebase Hosting, & editor dokumen.
   - Screenshot adb error ("no devices/emulators found") sudah disaring dan tidak dimasukkan.

4. 04_KODE_TEST_OTOMATIS/
   - widget_test.dart, viewmodels_test.dart, dashboard_widget_test.dart

YANG MASIH PERLU DITAMBAHKAN DARI HP UJI (BALQIS) SAAT MENYUSUN LAPORAN AKHIR:
- (Sudah ada di ZIP!) 25_hp_split_simulator_aman_bahaya.jpg menunjukkan layar Beranda HP saat AMAN & BAHAYA real-time dari Web Simulator.
- Yang belum ada: Foto/SS layar HP kondisi WASPADA, mode OFFLINE (matikan internet HP), layar Grafik, layar Riwayat, Tab Perangkat (RSSI/Baterai/Firmware + footer v1.0.0-rc.1 (Build 2)), uji font besar HP + Tema Gelap/Terang, dan ikon app terpasang.
- Link Google Drive untuk app-release.apk (488M) dan app-release.aab (133M) diupload terpisah karena ukuran besar.
"""


def add_if_exists(zf: zipfile.ZipFile, src: str, arcname: str, added: list[str]) -> None:
    if os.path.isfile(src):
        zf.write(src, arcname)
        added.append(arcname)


def main() -> None:
    ensure_generated_artifacts()
    added: list[str] = []

    with zipfile.ZipFile(OUT_ZIP, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("00_BACA_DULU_README.txt", build_readme_text())
        added.append("00_BACA_DULU_README.txt")

        # 1. Naskah & Dokumen Laporan
        docs_files = [
            (os.path.join(DOCS_DIR, "ISI_LAPORAN_PHASE4_LENGKAP.md"), "01_NASKAH_DAN_DOKUMEN_LAPORAN/ISI_LAPORAN_PHASE4_LENGKAP.md"),
            (os.path.join(DOCS_DIR, "LAPORAN_TESTING_PHASE4_SMART_KJA.docx"), "01_NASKAH_DAN_DOKUMEN_LAPORAN/LAPORAN_TESTING_PHASE4_SMART_KJA.docx"),
            (os.path.join(DOCS_DIR, "BUKTI_PHASE4_SMART_KJA.pdf"), "01_NASKAH_DAN_DOKUMEN_LAPORAN/BUKTI_PHASE4_SMART_KJA.pdf"),
            (os.path.join(DOCS_DIR, "SCRIPT_PRESENTASI_PHASE4.pdf"), "01_NASKAH_DAN_DOKUMEN_LAPORAN/SCRIPT_PRESENTASI_PHASE4.pdf"),
            (os.path.join(DOCS_DIR, "PHASE4_QA_REPORT.md"), "01_NASKAH_DAN_DOKUMEN_LAPORAN/PHASE4_QA_REPORT.md"),
            (os.path.join(PROJECT_DIR, "RELEASE_NOTES.md"), "01_NASKAH_DAN_DOKUMEN_LAPORAN/RELEASE_NOTES.md"),
        ]
        for src, arc in docs_files:
            add_if_exists(zf, src, arc, added)

        # 2. Log Mentah & Konfigurasi Non-Rahasia
        raw_files = [
            (os.path.join(EV_DIR, "flutter_test.txt"), "02_LOG_DAN_KONFIGURASI_RAW/flutter_test.txt"),
            (os.path.join(EV_DIR, "flutter_analyze.txt"), "02_LOG_DAN_KONFIGURASI_RAW/flutter_analyze.txt"),
            (os.path.join(EV_DIR, "apk_signature.txt"), "02_LOG_DAN_KONFIGURASI_RAW/apk_signature.txt"),
            (os.path.join(PROJECT_DIR, "android/app/src/main/AndroidManifest.xml"), "02_LOG_DAN_KONFIGURASI_RAW/AndroidManifest.xml"),
            (os.path.join(PROJECT_DIR, ".gitignore"), "02_LOG_DAN_KONFIGURASI_RAW/.gitignore"),
            (os.path.join(PROJECT_DIR, "pubspec.yaml"), "02_LOG_DAN_KONFIGURASI_RAW/pubspec.yaml"),
            (os.path.join(PROJECT_DIR, "analysis_options.yaml"), "02_LOG_DAN_KONFIGURASI_RAW/analysis_options.yaml"),
        ]
        for src, arc in raw_files:
            add_if_exists(zf, src, arc, added)

        # 3. Screenshot Lengkap (termasuk SS terminal auto-render + Pictures/Screenshots valid + Firefox Profiler & VS Code uploads)
        ss_files = [
            (os.path.join(EV_DIR, "ss_2_flutter_test_lengkap.png"), "03_SCREENSHOT_BUKTI_LAPTOP/01_flutter_test_lengkap.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-17-09.png"), "03_SCREENSHOT_BUKTI_LAPTOP/02_flutter_test_terminal_1.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-17-33.png"), "03_SCREENSHOT_BUKTI_LAPTOP/03_flutter_test_terminal_2.png"),
            (os.path.join(EV_DIR, "ss_1_flutter_analyze.png"), "03_SCREENSHOT_BUKTI_LAPTOP/04_flutter_analyze_lengkap.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-19-09.png"), "03_SCREENSHOT_BUKTI_LAPTOP/05_flutter_analyze_terminal.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-19-32.png"), "03_SCREENSHOT_BUKTI_LAPTOP/06_struktur_lib_terminal.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-21-53.png"), "03_SCREENSHOT_BUKTI_LAPTOP/07_struktur_lib_vscode.png"),
            (os.path.join(UPLOADED_DIR, "media_1796892624568_55359f98.png"), "03_SCREENSHOT_BUKTI_LAPTOP/08_performance_firefox_profiler.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-26-16.png"), "03_SCREENSHOT_BUKTI_LAPTOP/09_kode_repaint_boundary.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-26-42.png"), "03_SCREENSHOT_BUKTI_LAPTOP/10_kode_semantics.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-28-54.png"), "03_SCREENSHOT_BUKTI_LAPTOP/11_manifest_allowBackup_false.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-29-42.png"), "03_SCREENSHOT_BUKTI_LAPTOP/12_manifest_usesCleartextTraffic_false.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-30-01.png"), "03_SCREENSHOT_BUKTI_LAPTOP/13_manifest_INTERNET.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-30-40.png"), "03_SCREENSHOT_BUKTI_LAPTOP/14_gitignore_jks_keyproperties.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-32-18.png"), "03_SCREENSHOT_BUKTI_LAPTOP/15_terminal_manifest_gitignore.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-34-17.png"), "03_SCREENSHOT_BUKTI_LAPTOP/16_apksigner_verify_v2.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-35-15.png"), "03_SCREENSHOT_BUKTI_LAPTOP/17_firebase_console_rtdb_rules.png"),
            (os.path.join(EV_DIR, "ss_3_build_sign_adb.png"), "03_SCREENSHOT_BUKTI_LAPTOP/18_release_build_sign_adb_success.png"),
            (os.path.join(SCREENSHOTS_DIR, "Screenshot from 2026-12-10 15-37-21.png"), "03_SCREENSHOT_BUKTI_LAPTOP/19_pubspec_dan_ukuran_apk_aab.png"),
            (os.path.join(EV_DIR, "ss_4_deploy_dan_dokumen.png"), "03_SCREENSHOT_BUKTI_LAPTOP/20_deploy_hosting_dan_pdf.png"),
            (os.path.join(EV_DIR, "ss_5_aapt_dan_certs.png"), "03_SCREENSHOT_BUKTI_LAPTOP/20b_apksigner_print_certs_dan_aapt.png"),
            (os.path.join(UPLOADED_DIR, "media_1796892787751_ec2eb863.jpg"), "03_SCREENSHOT_BUKTI_LAPTOP/21_editor_release_notes.jpg"),
            (os.path.join(UPLOADED_DIR, "media_1796892810753_7162f4a5.jpg"), "03_SCREENSHOT_BUKTI_LAPTOP/22_editor_phase4_qa_report.jpg"),
            (os.path.join(UPLOADED_DIR, "media_1796892853463_ffd730c9.jpg"), "03_SCREENSHOT_BUKTI_LAPTOP/23_editor_analysis_options.jpg"),
            (os.path.join(UPLOADED_DIR, "media_1796892871578_d4fd438b.jpg"), "03_SCREENSHOT_BUKTI_LAPTOP/24_editor_pubspec_version.jpg"),
            (os.path.join(UPLOADED_DIR, "media_1796894300111_0508381c.jpg"), "03_SCREENSHOT_BUKTI_LAPTOP/25_hp_split_simulator_aman_bahaya.jpg"),
            (os.path.join(UPLOADED_DIR, "media_1796894171391_c16d4299.jpg"), "03_SCREENSHOT_BUKTI_LAPTOP/26_apksigner_print_certs_aapt_terminal.jpg"),
            (os.path.join(UPLOADED_DIR, "media_1796894233719_cf1e2cf5.jpg"), "03_SCREENSHOT_BUKTI_LAPTOP/27_git_push_tag_v1_0_0_rc1.jpg"),
        ]
        for src, arc in ss_files:
            add_if_exists(zf, src, arc, added)

        # 4. Kode Automated Test
        test_files = [
            (os.path.join(PROJECT_DIR, "test/widget_test.dart"), "04_KODE_TEST_OTOMATIS/widget_test.dart"),
            (os.path.join(PROJECT_DIR, "test/unit/viewmodels_test.dart"), "04_KODE_TEST_OTOMATIS/viewmodels_test.dart"),
            (os.path.join(PROJECT_DIR, "test/widget/dashboard_widget_test.dart"), "04_KODE_TEST_OTOMATIS/dashboard_widget_test.dart"),
        ]
        for src, arc in test_files:
            add_if_exists(zf, src, arc, added)

    size_mb = os.path.getsize(OUT_ZIP) / (1024 * 1024)
    print(f"✅ Paket ZIP lengkap berhasil dibuat ({len(added)} file, {size_mb:.2f} MB):")
    print(f"   {OUT_ZIP}")


if __name__ == "__main__":
    main()
