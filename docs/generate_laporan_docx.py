#!/usr/bin/env python3
"""Generate Word (.docx) Phase 4 Testing & Verification Report with embedded PNG screenshots."""

import os
import struct
import subprocess
import zipfile
from xml.sax.saxutils import escape

PROJECT_DIR = "/home/mizuuu/develop/smart_kja"
DOCS_DIR = os.path.join(PROJECT_DIR, "docs")
EV_DIR = os.path.join(DOCS_DIR, "evidence")
SS1_PATH = os.path.join(EV_DIR, "ss_1_flutter_analyze.png")
SS2_PATH = os.path.join(EV_DIR, "ss_2_flutter_test_lengkap.png")
SS3_PATH = os.path.join(EV_DIR, "ss_3_build_sign_adb.png")
SS4_PATH = os.path.join(EV_DIR, "ss_4_deploy_dan_dokumen.png")
SS5_PATH = "/home/mizuuu/.gemini/antigravity/brain/ff3f9f5e-19fa-4a22-b3dd-0389d0a9c1fb/.user_uploaded/media_1796892624568_55359f98.png"
OUT_DOCX = os.path.join(DOCS_DIR, "LAPORAN_TESTING_PHASE4_SMART_KJA.docx")


def ensure_screenshots() -> None:
    if all(os.path.isfile(p) for p in (SS1_PATH, SS2_PATH, SS3_PATH, SS4_PATH)):
        return
    env = os.environ.copy()
    env["NO_OPEN"] = "1"
    subprocess.run(
        ["bash", os.path.join(DOCS_DIR, "generate_ss_laporan.sh")],
        check=True,
        env=env,
    )


def png_dimensions_emu(path: str, max_width_emu: int = 5760000) -> tuple[int, int]:
    with open(path, "rb") as f:
        header = f.read(24)
    if header[:8] != b"\x89PNG\r\n\x1a\n":
        return max_width_emu, int(max_width_emu * 0.65)
    width_px, height_px = struct.unpack(">II", header[16:24])
    cx = max_width_emu
    cy = int(max_width_emu * (height_px / max(1, width_px)))
    return cx, cy


def p_xml(text: str, style: str | None = None, bold: bool = False, italic: bool = False,
          color: str | None = None, size_half_pts: int | None = None,
          space_before: int = 0, space_after: int = 100, align: str | None = None) -> str:
    ppr_parts = []
    if style:
        ppr_parts.append(f'<w:pStyle w:val="{escape(style)}"/>')
    if align:
        ppr_parts.append(f'<w:jc w:val="{escape(align)}"/>')
    ppr_parts.append(f'<w:spacing w:before="{space_before}" w:after="{space_after}"/>')
    ppr = f"<w:pPr>{''.join(ppr_parts)}</w:pPr>"

    rpr_parts = []
    if bold:
        rpr_parts.append("<w:b/>")
    if italic:
        rpr_parts.append("<w:i/>")
    if color:
        rpr_parts.append(f'<w:color w:val="{escape(color)}"/>')
    if size_half_pts:
        rpr_parts.append(f'<w:sz w:val="{size_half_pts}"/><w:szCs w:val="{size_half_pts}"/>')
    rpr = f"<w:rPr>{''.join(rpr_parts)}</w:rPr>" if rpr_parts else ""

    return f'<w:p>{ppr}<w:r>{rpr}<w:t xml:space="preserve">{escape(text)}</w:t></w:r></w:p>'


def bullet_xml(label: str, desc: str) -> str:
    return (
        '<w:p><w:pPr><w:ind w:left="360" w:hanging="180"/>'
        '<w:spacing w:before="20" w:after="60"/></w:pPr>'
        '<w:r><w:t xml:space="preserve">• </w:t></w:r>'
        f'<w:r><w:rPr><w:b/></w:rPr><w:t xml:space="preserve">{escape(label)}</w:t></w:r>'
        f'<w:r><w:t xml:space="preserve">{escape(desc)}</w:t></w:r></w:p>'
    )


def table_xml(headers: list[str], rows: list[list[str]], col_widths: list[int],
              center_cols: set[int] | None = None) -> str:
    center_cols = center_cols or set()
    grid_cols = "".join(f'<w:gridCol w:w="{w}"/>' for w in col_widths)
    tbl_pr = (
        '<w:tblPr>'
        '<w:tblW w:w="9638" w:type="dxa"/>'
        '<w:tblBorders>'
        '<w:top w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
        '<w:left w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
        '<w:bottom w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
        '<w:right w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
        '<w:insideH w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/>'
        '<w:insideV w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/>'
        '</w:tblBorders>'
        '<w:tblCellMar>'
        '<w:top w:w="80" w:type="dxa"/><w:left w:w="110" w:type="dxa"/>'
        '<w:bottom w:w="80" w:type="dxa"/><w:right w:w="110" w:type="dxa"/>'
        '</w:tblCellMar>'
        '</w:tblPr>'
    )

    def cell(text: str, width: int, is_header: bool = False, fill: str | None = None,
             centered: bool = False, bold_text: bool = False) -> str:
        shd = f'<w:shd w:val="clear" w:color="auto" w:fill="{fill}"/>' if fill else ""
        jc = '<w:jc w:val="center"/>' if centered else ""
        rpr = '<w:rPr><w:b/><w:sz w:val="18"/><w:szCs w:val="18"/>'
        if is_header:
            rpr += '<w:color w:val="0F294A"/>'
        elif text in {"LULUS", "BERHASIL", "VALID", "TERPASANG", "AKTIF", "SELESAI", "PASS"}:
            rpr += '<w:color w:val="0F8A4B"/>'
        rpr += "</w:rPr>" if (is_header or bold_text or text in {
            "LULUS", "BERHASIL", "VALID", "TERPASANG", "AKTIF", "SELESAI", "PASS"
        }) else '<w:rPr><w:sz w:val="18"/><w:szCs w:val="18"/></w:rPr>'
        return (
            f'<w:tc><w:tcPr><w:tcW w:w="{width}" w:type="dxa"/>{shd}<w:vAlign w:val="top"/></w:tcPr>'
            f'<w:p><w:pPr>{jc}<w:spacing w:before="0" w:after="0"/></w:pPr>'
            f'<w:r>{rpr}<w:t xml:space="preserve">{escape(text)}</w:t></w:r></w:p></w:tc>'
        )

    header_cells = "".join(
        cell(h, col_widths[i], is_header=True, fill="E8F1FF", centered=(i in center_cols))
        for i, h in enumerate(headers)
    )
    rows_xml = [f'<w:tr><w:trPr><w:tblHeader/><w:cantSplit/></w:trPr>{header_cells}</w:tr>']

    for r_idx, row in enumerate(rows):
        row_fill = "F8FAFC" if r_idx % 2 == 1 else None
        cells_xml = "".join(
            cell(
                val,
                col_widths[i],
                fill=row_fill,
                centered=(i in center_cols),
                bold_text=(i in center_cols and val in {
                    "LULUS", "BERHASIL", "VALID", "TERPASANG", "AKTIF", "SELESAI", "PASS"
                }),
            )
            for i, val in enumerate(row)
        )
        rows_xml.append(f'<w:tr><w:trPr><w:cantSplit/></w:trPr>{cells_xml}</w:tr>')

    return f'<w:tbl>{tbl_pr}<w:tblGrid>{grid_cols}</w:tblGrid>{"".join(rows_xml)}</w:tbl>'


def image_xml(rel_id: str, doc_pr_id: int, name: str, cx: int, cy: int) -> str:
    return (
        '<w:p><w:pPr><w:jc w:val="center"/><w:spacing w:before="80" w:after="60"/></w:pPr><w:r><w:drawing>'
        '<wp:inline distT="0" distB="0" distL="0" distR="0" '
        'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingmlDrawing">'
        f'<wp:extent cx="{cx}" cy="{cy}"/>'
        '<wp:effectExtent l="0" t="0" r="0" b="0"/>'
        f'<wp:docPr id="{doc_pr_id}" name="{escape(name)}"/>'
        '<wp:cNvGraphicFramePr><a:graphicFrameLocks noChangeAspect="1" '
        'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"/></wp:cNvGraphicFramePr>'
        '<a:graphic xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">'
        '<a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
        '<pic:pic xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">'
        '<pic:nvPicPr>'
        f'<pic:cNvPr id="{doc_pr_id}" name="{escape(name)}"/>'
        '<pic:cNvPicPr/>'
        '</pic:nvPicPr>'
        '<pic:blipFill>'
        f'<a:blip r:embed="{escape(rel_id)}" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"/>'
        '<a:stretch><a:fillRect/></a:stretch>'
        '</pic:blipFill>'
        '<pic:spPr>'
        f'<a:xfrm><a:off x="0" y="0"/><a:ext cx="{cx}" cy="{cy}"/></a:xfrm>'
        '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom>'
        '</pic:spPr>'
        '</pic:pic>'
        '</a:graphicData></a:graphic>'
        '</wp:inline></w:drawing></w:r></w:p>'
    )


def build_docx() -> None:
    ensure_screenshots()
    cx1, cy1 = png_dimensions_emu(SS1_PATH)
    cx2, cy2 = png_dimensions_emu(SS2_PATH)
    cx3, cy3 = png_dimensions_emu(SS3_PATH)
    cx4, cy4 = png_dimensions_emu(SS4_PATH)
    has_ss5 = os.path.isfile(SS5_PATH)
    cx5, cy5 = png_dimensions_emu(SS5_PATH) if has_ss5 else (0, 0)

    body_parts: list[str] = [
        p_xml("LAPORAN HASIL TESTING, QUALITY ENGINEERING, & RELEASE CANDIDATE 1 (PHASE 4)",
              style="Heading1", bold=True, color="0057CD", size_half_pts=30, space_after=60),
        p_xml("Proyek SMART KJA — Sistem Monitoring Kualitas Air Keramba Jaring Apung",
              bold=True, size_half_pts=22, space_after=40),
        p_xml("Versi Rilis: 1.0.0-rc.1+2 (Build 2)  •  Lokasi: Node KJA-01, Kampung Madong, Tanjungpinang  •  Tanggal: 10 & 17 Desember 2026",
              italic=True, color="475569", size_half_pts=18, space_after=140),

        p_xml("Identitas Kelompok 2 (Teknik Informatika UMRAH):", bold=True, size_half_pts=20, space_after=40),
        bullet_xml("1. Yehezkiel Alman Siambaton ", "(2401020110) — Security Review MASVS-lite"),
        bullet_xml("2. Nabil ", "(2401020073) — Live Demo, Integrasi Real-Time, & Release Build RC1"),
        bullet_xml("3. Balqis Manisa ", "(2401020069) — Automated Testing & Defect Resolution"),
        bullet_xml("4. Annisa Darmawan ", "(2401020087) — Code Quality & Refactoring"),
        bullet_xml("5. Rauf Hidayat ", "(2401020057) — Performance & Accessibility"),

        p_xml("1. Ringkasan Hasil Pengujian, Build RC1, & Deployment Terbaru",
              style="Heading2", bold=True, color="0057CD", size_half_pts=24, space_before=160, space_after=80),
        table_xml(
            ["No", "Tahapan / Perintah Uji", "Waktu / Durasi", "Hasil Aktual", "Status"],
            [
                ["1", "Static Analysis (flutter analyze)", "6,4 detik", "No issues found! (0 error, 0 warning)", "LULUS"],
                ["2", "Automated Testing (flutter test --reporter expanded)", "2 detik (00:02)", "18 / 18 test case lulus (All tests passed!)", "LULUS"],
                ["3", "Build Split-per-ABI Signed APK (--split-per-abi)", "146,8 detik", "app-arm64-v8a-release.apk (167M), armeabi-v7a (155M), x86_64 (168M)", "BERHASIL"],
                ["4", "Build Signed Release AAB (bundleRelease)", "63,1 detik", "Terbentuk app-release.aab (132M, --split-debug-info aktif)", "BERHASIL"],
                ["5", "Verifikasi Signature & Uji Negatif Release", "3,5 detik", "apksigner: Verifies (v2 scheme: true); tolak build tanpa key.properties", "VALID"],
                ["6", "Penguncian Firebase RTDB Rules & Simulator", "—", "Rules auth != null + .validate aktif (HTTP 401 anonim, TERKIRIM setelah login)", "AKTIF"],
                ["7", "Deploy Web App & Simulator (firebase deploy --only hosting)", "57,0 dtk + 27 dtk", "39 files terunggah ke https://smart-kja-nabil.web.app & /simulator", "AKTIF"],
                ["8", "Pembuatan Dokumen Bukti & Panduan Uji Lapangan", "10 & 17 Des 2026", "BUKTI_PHASE4_SMART_KJA.pdf, SCRIPT_PRESENTASI_PHASE4.pdf, PANDUAN_UJI_LAPANGAN_LANJUTAN.md", "SELESAI"],
            ],
            [520, 2700, 1450, 3668, 1300],
            center_cols={0, 4},
        ),

        p_xml("2. Rincian 18 Automated Test Cases (flutter test)",
              style="Heading2", bold=True, color="0057CD", size_half_pts=24, space_before=180, space_after=80),
        table_xml(
            ["No", "Berkas Uji", "Kategori", "Nama Test Case", "Hasil"],
            [
                ["1", "test/widget_test.dart", "Model & Enum", "WaterStatus parsing from string matches firmware expectations (incl. unknown)", "PASS"],
                ["2", "test/widget_test.dart", "Model & Payload", "SensorData.fromMap correctly parses values, telemetry, & source simulator", "PASS"],
                ["3", "test/widget_test.dart", "Formatter", "DateFormatter handles Indonesian decimal comma formatting", "PASS"],
                ["4", "test/widget_test.dart", "Formatter & RTC", "DateFormatter gracefully detects uncalibrated RTC (Year 2000)", "PASS"],
                ["5", "test/unit/viewmodels_test.dart", "Invariant Model", "isFresh returns true for recent data and false for stale data", "PASS"],
                ["6", "test/unit/viewmodels_test.dart", "Ambang Batas", "AppConstants thresholds maintain logical ordering", "PASS"],
                ["7", "test/unit/viewmodels_test.dart", "Formatter", "DateFormatter.formatFreshness formats relative ages properly", "PASS"],
                ["8", "test/unit/viewmodels_test.dart", "ViewModel", "DashboardViewModel loads cached snapshot, seeds sparklines, and reacts to BAHAYA stream event", "PASS"],
                ["9", "test/unit/viewmodels_test.dart", "ViewModel", "DashboardViewModel sets offline mode when stream emits error", "PASS"],
                ["10", "test/unit/viewmodels_test.dart", "ViewModel", "HistoryViewModel filters by date range and exports CSV", "PASS"],
                ["11", "test/unit/viewmodels_test.dart", "ViewModel", "ChartViewModel computes min, avg, max and switches parameter", "PASS"],
                ["12", "test/unit/viewmodels_test.dart", "Persistence", "SettingsViewModel persists theme mode, alarm toggle, and last feeding time", "PASS"],
                ["13", "test/widget/dashboard_widget_test.dart", "Widget Core", "StatusBannerCard renders AMAN, WASPADA, BAHAYA, UNKNOWN states", "PASS"],
                ["14", "test/widget/dashboard_widget_test.dart", "Widget Core", "SensorCard renders metric and handles single-point sparkline", "PASS"],
                ["15", "test/widget/dashboard_widget_test.dart", "Integrasi Screen", "DashboardScreen renders Kampung Madong, sensor cards, and records feeding", "PASS"],
                ["16", "test/widget/dashboard_widget_test.dart", "Integrasi Screen", "ProfileScreen shows live device telemetry and location without user account or logout", "PASS"],
                ["17", "test/widget/dashboard_widget_test.dart", "Integrasi Screen", "HistoryScreen displays telemetry rows and CSV export dialog (Salin & Simpan .CSV)", "PASS"],
                ["18", "test/widget/dashboard_widget_test.dart", "Integrasi UI & Tema", "DashboardScreen displays SIMULASI badge for simulator payload & ChartScreen opens threshold rules", "PASS"],
            ],
            [520, 2350, 1450, 4318, 1000],
            center_cols={0, 4},
        ),

        p_xml("3. Kendala Teknis & Penyelesaian Saat Pengujian & Deploy",
              style="Heading2", bold=True, color="0057CD", size_half_pts=24, space_before=180, space_after=80),
        table_xml(
            ["No", "Kendala yang Ditemukan", "Penyebab Teknis", "Tindakan Penyelesaian & Hasil"],
            [
                ["1", "Password keystore hardcoded & fallback debug signing", "build_phase4_rc1.sh menyimpan password keystore dan build.gradle.kts memakai fallback debug.", "Password dihapus diganti prompt_secret, keystore dirotasi, dan build.gradle.kts menolak release tanpa key.properties (GradleException)."],
                ["2", "Firebase RTDB Rules terbuka & potensi false-positive AMAN", "Rules awal .write: true dan WaterStatus.fromString memetakan null ke AMAN.", "Rules database.rules.json dikunci (auth != null + .validate) + tambah WaterStatus.unknown & login operator@smartkja.id."],
                ["3", "Ukuran fat APK (488M) & biner llvm-strip NDK absen", "APK menggabungkan semua ABI tanpa strip simbol.", "Build menggunakan --split-per-abi --split-debug-info sehingga app-arm64-v8a-release.apk turun menjadi 167M (~3x lebih ringan)."],
                ["4", "Defect UI, tema gelap, & ekspor CSV (DEF-01 s.d. DEF-05)", "BoxConstraints Button infinite width, missing INTERNET permission, locale id_ID, status LIVE, ekspor CSV hanya preview, dan tema gelap statis.", "Seluruh defect selesai, tema gelap adaptif, Ekspor CSV bisa Salin/Simpan .CSV, 18/18 test lulus, dan 0 issue di flutter analyze."],
            ],
            [520, 2500, 3100, 3518],
            center_cols={0},
        ),

        p_xml("4. Lampiran Screenshot Bukti Eksekusi Terminal Terbaru",
              style="Heading2", bold=True, color="0057CD", size_half_pts=24, space_before=180, space_after=80),
        p_xml("Gambar 4.1 — Ekstraksi Referensi & Static Analysis (flutter analyze — No issues found!)",
              bold=True, size_half_pts=18, space_after=40),
        image_xml("rIdImg1", 1, "ss_1_flutter_analyze.png", cx1, cy1),
        p_xml("Sumber log: docs/evidence/flutter_analyze.txt (17 Desember 2026).",
              italic=True, color="475569", size_half_pts=16, align="center", space_after=120),

        p_xml("Gambar 4.2 — Eksekusi Lengkap 18/18 Automated Tests (flutter test --reporter expanded)",
              bold=True, size_half_pts=18, space_after=40),
        image_xml("rIdImg2", 2, "ss_2_flutter_test_lengkap.png", cx2, cy2),
        p_xml("Sumber log: docs/evidence/flutter_test.txt — 18/18 tests passed dalam 2 detik.",
              italic=True, color="475569", size_half_pts=16, align="center", space_after=120),

        p_xml("Gambar 4.3 — Build Signed APK/AAB RC1, Verifikasi apksigner, & Instalasi ADB di HP Uji",
              bold=True, size_half_pts=18, space_after=40),
        image_xml("rIdImg3", 3, "ss_3_build_sign_adb.png", cx3, cy3),
        p_xml("Sumber log: docs/evidence/apk_signature.txt & terminal instalasi ADB RC1.",
              italic=True, color="475569", size_half_pts=16, align="center", space_after=120),

        p_xml("Gambar 4.4 — Build & Deploy Firebase Hosting Web/Simulator + Generate Dokumen PDF",
              bold=True, size_half_pts=18, space_after=40),
        image_xml("rIdImg4", 4, "ss_4_deploy_dan_dokumen.png", cx4, cy4),
        p_xml("Endpoint aktif: https://smart-kja-nabil.web.app & https://smart-kja-nabil.web.app/simulator.",
              italic=True, color="475569", size_half_pts=16, align="center", space_after=120),
    ]
    if has_ss5:
        body_parts.extend([
            p_xml("Gambar 4.5 — Profiling Performa Real-Time Aplikasi Web (Firefox Profiler — 3,4 detik)",
                  bold=True, size_half_pts=18, space_after=40),
            image_xml("rIdImg5", 5, "ss_firefox_profiler.png", cx5, cy5),
            p_xml("Proses smart-kja-nabil.web.app (PID: 1705) stabil, main thread ringan (promise callback 1.0ms).",
                  italic=True, color="475569", size_half_pts=16, align="center", space_after=120),
        ])

    body_parts.extend([
        p_xml("5. Ringkasan Jawaban Teknis Tambahan Penyusun Laporan",
              style="Heading2", bold=True, color="0057CD", size_half_pts=24, space_before=160, space_after=80),
        bullet_xml("a. Status Aturan Firebase RTDB: ", "Sudah dikunci dan tervalidasi di database.rules.json serta di-publish di Firebase Console (auth != null, append-only /history, dan regex status AMAN|WASPADA|BAHAYA). Teruji menolak write anonim (HTTP 401) dan sukses setelah login operator@smartkja.id."),
        bullet_xml("b. Firmware receiver.ino & secrets.h: ", "Firmware mikrokontroler berada di modul ESP32 terpisah (tidak termasuk repo Flutter ini); sisi aplikasi & script build sudah memisahkan kredensial/keystore (.gitignore), menghapus password hardcoded di build_phase4_rc1.sh, dan merotasi keystore baru."),
        bullet_xml("c. Tag GitHub v1.0.0-rc1: ", "Sudah dibuat dan di-push ke GitHub (tag v1.0.0-rc1 pada 29ae2ce, dilanjutkan commit perbaikan keamanan & UI 0b88905 dan 5531ea1 di origin/main)."),
        bullet_xml("d. Sumber Telemetri RSSI/Baterai/Tegangan: ", "Saat ini baru Web Simulator (simulator/index.html, source: 'simulator') yang mengirim RSSI, baterai, tegangan, loraFreq, mac, firmware, & lokasi; aplikasi Flutter membedakan lencana SIMULASI vs GATEWAY secara otomatis."),
        bullet_xml("e. Mekanisme Alarm Bahaya: ", "Menggunakan getar (HapticFeedback.heavyImpact), suara alert sistem (SystemSound.play), dan banner in-app SnackBar di DashboardScreen (belum push notification tray latar belakang)."),
        bullet_xml("f. Status Commit Phase 4: ", "3 commit Phase 4 (29ae2ce, 0b88905, dan 5531ea1) di-push oleh akun nabilanaufal12 di atas commit awal ef8ff49."),
    ])

    content_types = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Default Extension="png" ContentType="image/png"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>"""

    root_rels = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>"""

    doc_rels = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rIdStyles" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
  <Relationship Id="rIdImg1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/ss1.png"/>
  <Relationship Id="rIdImg2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/ss2.png"/>
  <Relationship Id="rIdImg3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/ss3.png"/>
  <Relationship Id="rIdImg4" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/ss4.png"/>
""" + ('  <Relationship Id="rIdImg5" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/ss5.png"/>\n' if has_ss5 else "") + "</Relationships>"

    styles_xml = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:docDefaults>
    <w:rPrDefault>
      <w:rPr>
        <w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri"/>
        <w:sz w:val="20"/>
        <w:szCs w:val="20"/>
        <w:color w:val="0F172A"/>
      </w:rPr>
    </w:rPrDefault>
  </w:docDefaults>
  <w:style w:type="paragraph" w:default="1" w:styleId="Normal">
    <w:name w:val="Normal"/>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Heading1">
    <w:name w:val="heading 1"/>
    <w:basedOn w:val="Normal"/>
    <w:pPr><w:keepNext/></w:pPr>
    <w:rPr><w:b/><w:sz w:val="30"/><w:szCs w:val="30"/><w:color w:val="0057CD"/></w:rPr>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Heading2">
    <w:name w:val="heading 2"/>
    <w:basedOn w:val="Normal"/>
    <w:pPr><w:keepNext/></w:pPr>
    <w:rPr><w:b/><w:sz w:val="24"/><w:szCs w:val="24"/><w:color w:val="0057CD"/></w:rPr>
  </w:style>
</w:styles>"""

    document_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        f'<w:body>{"".join(body_parts)}'
        '<w:sectPr>'
        '<w:pgSz w:w="11906" w:h="16838"/>'
        '<w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134"/>'
        '</w:sectPr>'
        '</w:body></w:document>'
    )

    with zipfile.ZipFile(OUT_DOCX, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("[Content_Types].xml", content_types)
        zf.writestr("_rels/.rels", root_rels)
        zf.writestr("word/_rels/document.xml.rels", doc_rels)
        zf.writestr("word/styles.xml", styles_xml)
        zf.writestr("word/document.xml", document_xml)
        zf.write(SS1_PATH, "word/media/ss1.png")
        zf.write(SS2_PATH, "word/media/ss2.png")
        zf.write(SS3_PATH, "word/media/ss3.png")
        zf.write(SS4_PATH, "word/media/ss4.png")
        if has_ss5:
            zf.write(SS5_PATH, "word/media/ss5.png")

    print(f"✅ Dokumen Word berhasil dibuat: {OUT_DOCX}")
    if os.environ.get("NO_OPEN") != "1":
        subprocess.Popen(["xdg-open", OUT_DOCX], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


if __name__ == "__main__":
    build_docx()
