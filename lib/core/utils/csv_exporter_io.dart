import 'dart:io';

Future<String?> saveCsvFileImpl(String filename, String content) async {
  final payload = '\uFEFF$content';
  if (Platform.isAndroid) {
    final downloadDir = Directory('/storage/emulated/0/Download');
    try {
      if (await downloadDir.exists()) {
        final file = File('${downloadDir.path}/$filename');
        await file.writeAsString(payload);
        return file.path;
      }
    } catch (_) {
      // Fallback to app temp directory if Download folder is restricted.
    }
  }
  final home = Platform.environment['HOME'];
  if (!Platform.isAndroid && !Platform.isIOS && home != null) {
    final desktopDownloads = Directory('$home/Downloads');
    try {
      if (await desktopDownloads.exists()) {
        final file = File('${desktopDownloads.path}/$filename');
        await file.writeAsString(payload);
        return file.path;
      }
    } catch (_) {
      // Fallback below.
    }
  }
  final fallbackFile = File('${Directory.systemTemp.path}/$filename');
  await fallbackFile.writeAsString(payload);
  return fallbackFile.path;
}
