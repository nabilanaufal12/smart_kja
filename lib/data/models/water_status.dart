enum WaterStatus {
  aman,
  waspada,
  bahaya,
  unknown,
}

extension WaterStatusExtension on WaterStatus {
  String get label {
    switch (this) {
      case WaterStatus.aman:
        return 'AMAN';
      case WaterStatus.waspada:
        return 'WASPADA';
      case WaterStatus.bahaya:
        return 'BAHAYA';
      case WaterStatus.unknown:
        return 'TIDAK VALID';
    }
  }

  String get description {
    switch (this) {
      case WaterStatus.aman:
        return 'Kualitas air dalam kondisi normal';
      case WaterStatus.waspada:
        return 'Perlu perhatian khusus';
      case WaterStatus.bahaya:
        return 'Segera periksa kondisi tambak!';
      case WaterStatus.unknown:
        return 'Status kualitas air tidak valid atau tidak dikenali';
    }
  }

  static WaterStatus fromString(String? value) {
    if (value == null) return WaterStatus.unknown;
    switch (value.toUpperCase().trim()) {
      case 'AMAN':
        return WaterStatus.aman;
      case 'WASPADA':
        return WaterStatus.waspada;
      case 'BAHAYA':
        return WaterStatus.bahaya;
      default:
        return WaterStatus.unknown;
    }
  }
}
